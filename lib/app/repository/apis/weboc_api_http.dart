import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../../mvvm/model/duty_result.dart';
import '../../mvvm/model/result.dart';
import '../../services/log_service.dart';
import 'weboc_api.dart';
import 'weboc_parser.dart';

/// WeBOC duty lookup over plain HTTP (spec §5.3, DEVELOPER_GUIDE.md):
///
/// 1. GET the base page; the 302 carries the `(S(...))` session URL.
/// 2. Read `__VIEWSTATE` / `__VIEWSTATEGENERATOR` / `__EVENTVALIDATION`.
/// 3. POST the IMEI form to the session URL and parse the answer.
///
/// Redirects are followed by hand so the session URL is known on every
/// platform and in tests. Hidden fields are cached in memory (they are not
/// tied to a session); on `Error.aspx` or an empty result the cache is dropped
/// and the full flow runs once more. Never throws.
class HttpWebocApi implements WebocApi {
  HttpWebocApi({
    http.Client? client,
    DateTime Function()? now,
    this.requestTimeout = const Duration(seconds: 30),
    this.fieldsTtl = const Duration(hours: 6),
  }) : _client = client ?? _defaultClient(),
       _now = now ?? DateTime.now;

  static final baseUrl = Uri.parse('https://www.weboc.gov.pk/Shared/MobileDeviceDutyInformation.aspx');
  static const userAgent =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Mobile Safari/537.36';
  static const connectTimeout = Duration(seconds: 20);
  static const _maxRedirects = 5;

  final http.Client _client;
  final DateTime Function() _now;

  /// Total time allowed for one request (headers + body).
  final Duration requestTimeout;

  /// How long cached hidden fields are trusted before a fresh GET.
  final Duration fieldsTtl;

  WebocHiddenFields? _fields;
  DateTime? _fieldsAt;

  static http.Client _defaultClient() => IOClient(
    HttpClient()
      ..connectionTimeout = connectTimeout
      ..userAgent = userAgent,
  );

  /// Drops cached hidden fields (tests, or after a site change).
  void clearCache() {
    _fields = null;
    _fieldsAt = null;
  }

  @override
  Future<Result<DutyResult>> lookup(String imei) async {
    final r = await _lookup(imei);
    // Site changes and unexpected errors go to the local log (journey 17);
    // the log masks IMEIs. Network weather (offline, timeout) is not logged.
    if (r case Err(:final failure)
        when failure.kind == FailureKind.siteChanged ||
            failure.kind == FailureKind.server ||
            failure.kind == FailureKind.unknown) {
      LogService.log('WeBOC ${failure.kind.name}: ${failure.detail ?? failure.code ?? ''}');
    }
    return r;
  }

  Future<Result<DutyResult>> _lookup(String imei) async {
    final digits = imei.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return const Err(Failure.unknown('WeBOC: empty IMEI'));
    try {
      final first = await _attempt(digits, useCache: true);
      if (first != null) return first;
      clearCache();
      final second = await _attempt(digits, useCache: false);
      return second ?? const Err(Failure.siteChanged('WeBOC: Error.aspx or empty result twice'));
    } on _Fail catch (f) {
      return Err(f.failure);
    } on TimeoutException {
      return const Err(Failure.timeout());
    } on SocketException {
      return const Err(Failure.noInternet());
    } on http.ClientException {
      return const Err(Failure.noInternet());
    } on HandshakeException catch (e) {
      return Err(Failure.unknown('WeBOC TLS: $e'));
    } on Object catch (e) {
      return Err(Failure.unknown('WeBOC: $e'));
    }
  }

  /// One pass of the flow. Returns null when it should be retried from scratch.
  Future<Result<DutyResult>?> _attempt(String imei, {required bool useCache}) async {
    final cached = useCache ? _validCache() : null;
    final page = await _openSession(needHtml: cached == null);
    if (page == null) return null;

    var fields = cached;
    if (page.html != null) {
      fields = WebocParser.hiddenFields(page.html!);
      if (fields == null) return null; // empty / changed page
      _fields = fields;
      _fieldsAt = _now();
    }

    final post = http.Request('POST', page.url)
      ..followRedirects = false
      ..headers['User-Agent'] = userAgent
      ..bodyFields = {
        '__VIEWSTATE': fields!.viewState,
        '__VIEWSTATEGENERATOR': fields.viewStateGenerator,
        '__VIEWSTATEENCRYPTED': '',
        '__EVENTVALIDATION': fields.eventValidation,
        r'MobileDeviceDutyInformation$IMEI_Search': imei,
        r'MobileDeviceDutyInformation$IMEI_Search_btn': 'Search',
      };
    final res = await _send(post);
    // Any redirect after the POST means Error.aspx or a dead session: retry.
    if (res.isRedirect || (res.statusCode >= 300 && res.statusCode < 400)) return null;
    _checkStatus(res.statusCode);
    final html = _body(res);
    if (WebocParser.isErrorPage(url: page.url, html: html)) return null;
    final parsed = WebocParser.parse(html);
    if (parsed case Err(failure: Failure(kind: FailureKind.siteChanged))) return null;
    return parsed;
  }

  WebocHiddenFields? _validCache() {
    final at = _fieldsAt;
    if (_fields == null || at == null) return null;
    if (_now().difference(at) > fieldsTtl) return null;
    return _fields;
  }

  /// Follows the base URL to its `(S(...))` session URL. With [needHtml] false
  /// it stops at the first Location that points at the duty page (cached fields
  /// trick from the guide). Returns null when the chain lands on Error.aspx.
  Future<_Page?> _openSession({required bool needHtml}) async {
    var url = baseUrl;
    for (var hop = 0; hop <= _maxRedirects; hop++) {
      final req = http.Request('GET', url)
        ..followRedirects = false
        ..headers['User-Agent'] = userAgent;
      final res = await _send(req);
      if (res.statusCode >= 300 && res.statusCode < 400) {
        final location = res.headers['location'];
        if (location == null || location.isEmpty) {
          throw const _Fail(Failure.siteChanged('WeBOC: redirect without Location'));
        }
        final next = url.resolve(location);
        if (WebocParser.isErrorPage(url: next)) return null;
        if (!needHtml && _isSessionUrl(next)) return _Page(next, null);
        url = next;
        continue;
      }
      _checkStatus(res.statusCode);
      if (WebocParser.isErrorPage(url: url)) return null;
      return _Page(url, _body(res));
    }
    throw const _Fail(Failure.siteChanged('WeBOC: too many redirects'));
  }

  static bool _isSessionUrl(Uri u) =>
      u.path.contains('(S(') && u.path.toLowerCase().endsWith('mobiledevicedutyinformation.aspx');

  Future<http.Response> _send(http.BaseRequest req) async {
    final streamed = await _client.send(req).timeout(requestTimeout);
    return http.Response.fromStream(streamed).timeout(requestTimeout);
  }

  static void _checkStatus(int code) {
    if (code == 429) throw const _Fail(Failure.rateLimited());
    if (code < 200 || code >= 300) throw _Fail(Failure.server(code));
  }

  static String _body(http.Response res) => utf8.decode(res.bodyBytes, allowMalformed: true);
}

class _Page {
  const _Page(this.url, this.html);
  final Uri url;
  final String? html;
}

class _Fail implements Exception {
  const _Fail(this.failure);
  final Failure failure;
}

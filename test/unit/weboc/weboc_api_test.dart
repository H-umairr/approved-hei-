import 'dart:async';
import 'dart:io';

import 'package:approved_hai/app/mvvm/model/duty_result.dart';
import 'package:approved_hai/app/mvvm/model/result.dart';
import 'package:approved_hai/app/repository/apis/weboc_api_http.dart';
import 'package:approved_hai/app/repository/apis/weboc_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

const _session = '/(S(1hiasv0olrw04x1szfwq1bo1))/Shared/MobileDeviceDutyInformation.aspx';
const _imei = '356938035643809';

/// A fake WeBOC: base GET → 302 to the session URL, session GET → form page,
/// POST → whatever [post] returns for that attempt.
class FakeWeboc {
  FakeWeboc({required this.post});

  final http.Response Function(http.Request request, int attempt) post;
  final requests = <http.Request>[];
  int get posts => requests.where((r) => r.method == 'POST').length;
  int get sessionGets => requests.where((r) => r.method == 'GET' && r.url.path == _session).length;
  int get baseGets =>
      requests.where((r) => r.method == 'GET' && r.url.path == '/Shared/MobileDeviceDutyInformation.aspx').length;

  late final client = MockClient((request) async {
    requests.add(request);
    if (request.method == 'GET' && request.url.path == '/Shared/MobileDeviceDutyInformation.aspx') {
      return http.Response('', 302, headers: {'location': _session});
    }
    if (request.method == 'GET' && request.url.path == _session) {
      return http.Response(fixture('weboc_not_found.html'), 200, headers: {'content-type': 'text/html; charset=utf-8'});
    }
    if (request.method == 'POST' && request.url.path == _session) {
      return post(request, posts);
    }
    return http.Response('unexpected ${request.method} ${request.url}', 404);
  });
}

http.Response _html(String name) =>
    http.Response(fixture(name), 200, headers: {'content-type': 'text/html; charset=utf-8'});

void main() {
  test('found: GET follows the session redirect, POSTs the form, parses the duty', () async {
    final fake = FakeWeboc(post: (_, _) => _html('weboc_found.html'));
    final api = HttpWebocApi(client: fake.client);

    final r = await api.lookup(_imei);

    final duty = r.valueOrNull! as DutyFound;
    expect(duty.totalPkr, 5784.0);
    expect(duty.device.model, 'N900');

    final post = fake.requests.last;
    expect(post.method, 'POST');
    expect(post.url.toString(), 'https://www.weboc.gov.pk$_session');
    expect(post.headers['User-Agent'], contains('Mozilla/5.0'));
    expect(post.bodyFields[r'MobileDeviceDutyInformation$IMEI_Search'], _imei);
    expect(post.bodyFields[r'MobileDeviceDutyInformation$IMEI_Search_btn'], 'Search');
    expect(post.bodyFields['__VIEWSTATEENCRYPTED'], '');
    expect(post.bodyFields['__VIEWSTATEGENERATOR'], 'AFFD74A6');
    expect(post.bodyFields['__VIEWSTATE'], WebocParser.hiddenFields(fixture('weboc_not_found.html'))!.viewState);
    expect(post.bodyFields['__EVENTVALIDATION'], isNotEmpty);
    expect(fake.requests.every((r) => !r.followRedirects), isTrue);
  });

  test('not found: returns DutyNotFound', () async {
    final fake = FakeWeboc(post: (_, _) => _html('weboc_not_found.html'));
    final r = await HttpWebocApi(client: fake.client).lookup(_imei);
    expect(r.valueOrNull, const DutyNotFound('No Record Found.'));
  });

  test('second lookup reuses cached hidden fields with a fresh session URL', () async {
    final fake = FakeWeboc(post: (_, _) => _html('weboc_found.html'));
    final api = HttpWebocApi(client: fake.client);
    await api.lookup(_imei);
    final r = await api.lookup(_imei);
    expect(r.isOk, isTrue);
    expect(fake.baseGets, 2);
    expect(fake.sessionGets, 1, reason: 'cached fields skip the form-page GET');
    expect(fake.posts, 2);
  });

  test('cached fields expire after the TTL', () async {
    var now = DateTime(2026, 12, 3, 9);
    final fake = FakeWeboc(post: (_, _) => _html('weboc_found.html'));
    final api = HttpWebocApi(client: fake.client, now: () => now, fieldsTtl: const Duration(hours: 1));
    await api.lookup(_imei);
    now = now.add(const Duration(hours: 2));
    await api.lookup(_imei);
    expect(fake.sessionGets, 2);
  });

  test('Error.aspx then success: drops the cache and retries the full flow once', () async {
    final fake = FakeWeboc(
      post: (_, attempt) => attempt == 1
          ? http.Response('', 302, headers: {'location': '/(S(1hiasv0olrw04x1szfwq1bo1))/Error.aspx'})
          : _html('weboc_found.html'),
    );
    final r = await HttpWebocApi(client: fake.client).lookup(_imei);
    expect(r.valueOrNull, isA<DutyFound>());
    expect(fake.posts, 2);
    expect(fake.sessionGets, 2, reason: 'retry runs the full flow again');
  });

  test('Error.aspx twice → siteChanged', () async {
    final fake = FakeWeboc(post: (_, _) => http.Response('', 302, headers: {'location': '/(S(x))/Error.aspx'}));
    final r = await HttpWebocApi(client: fake.client).lookup(_imei);
    expect(r.failureOrNull?.kind, FailureKind.siteChanged);
    expect(fake.posts, 2);
  });

  test('mutated page missing the total → retried once, then siteChanged', () async {
    final mutated = fixture('weboc_found.html').replaceAll(WebocParser.totalId, 'Renamed_Total');
    final fake = FakeWeboc(post: (_, _) => http.Response(mutated, 200));
    final r = await HttpWebocApi(client: fake.client).lookup(_imei);
    expect(r.failureOrNull?.kind, FailureKind.siteChanged);
    expect(fake.posts, 2);
  });

  test('timeout → Failure.timeout', () async {
    final client = MockClient((_) => Completer<http.Response>().future);
    final api = HttpWebocApi(client: client, requestTimeout: const Duration(milliseconds: 50));
    final r = await api.lookup(_imei);
    expect(r.failureOrNull, const Failure.timeout());
  });

  test('no connection → Failure.noInternet', () async {
    final socket = MockClient((_) async => throw const SocketException('Failed host lookup: www.weboc.gov.pk'));
    expect((await HttpWebocApi(client: socket).lookup(_imei)).failureOrNull, const Failure.noInternet());

    final client = MockClient((_) async => throw http.ClientException('Connection closed'));
    expect((await HttpWebocApi(client: client).lookup(_imei)).failureOrNull, const Failure.noInternet());
  });

  test('server 500 → Failure.server(500)', () async {
    final client = MockClient((_) async => http.Response('oops', 500));
    final r = await HttpWebocApi(client: client).lookup(_imei);
    expect(r.failureOrNull, const Failure.server(500));
  });

  test('server 500 on the POST → Failure.server(500)', () async {
    final fake = FakeWeboc(post: (_, _) => http.Response('oops', 500));
    final r = await HttpWebocApi(client: fake.client).lookup(_imei);
    expect(r.failureOrNull, const Failure.server(500));
  });

  test('unexpected exceptions become Failure.unknown, never a throw', () async {
    final client = MockClient((_) async => throw StateError('boom'));
    final r = await HttpWebocApi(client: client).lookup(_imei);
    expect(r.failureOrNull?.kind, FailureKind.unknown);
  });
}

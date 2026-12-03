import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../mvvm/model/result.dart';
import '../../services/prefs_service.dart';

/// Where a USD→PKR rate came from.
enum FxSource {
  /// Fetched today (live, or today's cached fetch).
  live,

  /// An earlier day's fetch, used because today's failed.
  stored,

  /// The rate bundled in `tax_slabs.json`; nothing was ever fetched.
  bundled,

  /// Typed in by the user.
  manual,
}

/// PKR per US$ and where it came from.
class FxRate {
  const FxRate({required this.pkrPerUsd, required this.source, this.date, this.fetchedAt});

  final double pkrPerUsd;
  final FxSource source;

  /// The day the rate applies to (API `date`, or the bundled rate's day).
  final DateTime? date;

  /// When the app fetched it.
  final DateTime? fetchedAt;

  FxRate copyWith({FxSource? source}) =>
      FxRate(pkrPerUsd: pkrPerUsd, source: source ?? this.source, date: date, fetchedAt: fetchedAt);

  @override
  bool operator ==(Object other) =>
      other is FxRate &&
      other.pkrPerUsd == pkrPerUsd &&
      other.source == source &&
      other.date == date &&
      other.fetchedAt == fetchedAt;

  @override
  int get hashCode => Object.hash(pkrPerUsd, source, date, fetchedAt);

  @override
  String toString() => 'FxRate($pkrPerUsd, ${source.name}${date == null ? '' : ', $date'})';
}

/// USD→PKR from the fawazahmed0 currency API (CC0, spec §5.6): jsDelivr first,
/// the Cloudflare Pages mirror second, at most one successful fetch a day.
/// The rate and fetch time live in SharedPreferences under our own keys.
/// Offline it falls back to the last stored rate, then the bundled rate. A
/// user override wins over everything. Never throws.
class FxApi {
  FxApi({
    required this._client,
    required this._prefs,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 8),
  }) : _now = now ?? DateTime.now;

  static const primaryUrl = 'https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies/usd.json';
  static const mirrorUrl = 'https://latest.currency-api.pages.dev/v1/currencies/usd.json';

  static const keyRate = 'fx_usd_pkr';
  static const keyRateDate = 'fx_rate_date';
  static const keyFetchedAt = 'fx_fetched_at';
  static const keyOverride = 'fx_override';

  /// A USD→PKR rate outside this range is treated as a broken response.
  static const double minSane = 50;
  static const double maxSane = 5000;

  final http.Client _client;
  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Duration timeout;

  /// The user's own rate, if set.
  double? get overrideRate => _prefs.getDouble(keyOverride);

  /// Sets (or with null, clears) the user's own rate. Ignores non-positive values.
  Future<void> setOverride(double? rate) async {
    if (rate == null) {
      await _prefs.remove(keyOverride);
    } else if (rate.isFinite && rate > 0) {
      await _prefs.setDouble(keyOverride, rate);
    }
  }

  /// The last fetched rate, labelled [FxSource.live] if fetched today, else [FxSource.stored].
  FxRate? get stored {
    final rate = _prefs.getDouble(keyRate);
    if (rate == null) return null;
    final fetched = DateTime.tryParse(_prefs.getString(keyFetchedAt) ?? '');
    final date = DateTime.tryParse(_prefs.getString(keyRateDate) ?? '');
    return FxRate(
      pkrPerUsd: rate,
      source: fetched != null && _sameDay(fetched, _now()) ? FxSource.live : FxSource.stored,
      date: date,
      fetchedAt: fetched,
    );
  }

  /// The rate to use now: override → today's fetch → a new fetch → last stored → [bundledRate].
  /// [force] skips the once-a-day cache (pull to refresh). Always [Ok] in practice.
  Future<Result<FxRate>> current({required double bundledRate, DateTime? bundledDate, bool force = false}) async {
    try {
      final manual = overrideRate;
      if (manual != null) return Ok(FxRate(pkrPerUsd: manual, source: FxSource.manual));

      final last = stored;
      if (!force && last != null && last.source == FxSource.live) return Ok(last);

      final fetched = await fetch();
      if (fetched case Ok()) return fetched;

      if (last != null) return Ok(last.copyWith(source: FxSource.stored));
      return Ok(FxRate(pkrPerUsd: bundledRate, source: FxSource.bundled, date: bundledDate));
    } catch (_) {
      return Ok(FxRate(pkrPerUsd: bundledRate, source: FxSource.bundled, date: bundledDate));
    }
  }

  /// Network only: primary, then mirror. Stores the rate on success.
  Future<Result<FxRate>> fetch() async {
    var result = await _get(primaryUrl);
    if (result is Err) result = await _get(mirrorUrl);
    if (result case Ok(:final value)) {
      await _prefs.setDouble(keyRate, value.pkrPerUsd);
      await _prefs.setString(keyFetchedAt, value.fetchedAt!.toIso8601String());
      if (value.date != null) await _prefs.setString(keyRateDate, value.date!.toIso8601String());
    }
    return result;
  }

  Future<Result<FxRate>> _get(String url) async {
    try {
      final res = await _client.get(Uri.parse(url)).timeout(timeout);
      if (res.statusCode != 200) return Err(Failure.server(res.statusCode));
      final json = jsonDecode(res.body);
      final rate = json is Map<String, dynamic> && json['usd'] is Map ? (json['usd'] as Map)['pkr'] : null;
      if (rate is! num || rate < minSane || rate > maxSane) return const Err(Failure.siteChanged('fx: no usd.pkr'));
      final date = json['date'] is String ? DateTime.tryParse(json['date'] as String) : null;
      return Ok(FxRate(pkrPerUsd: rate.toDouble(), source: FxSource.live, date: date, fetchedAt: _now()));
    } on TimeoutException {
      return const Err(Failure.timeout());
    } on SocketException {
      return const Err(Failure.noInternet());
    } on http.ClientException {
      return const Err(Failure.noInternet());
    } on FormatException catch (e) {
      return Err(Failure.siteChanged('fx: $e'));
    } catch (e) {
      return Err(Failure.unknown('fx: $e'));
    }
  }

  static bool _sameDay(DateTime a, DateTime b) {
    final x = a.toLocal(), y = b.toLocal();
    return x.year == y.year && x.month == y.month && x.day == y.day;
  }
}

/// HTTP client for the rate fetch; tests override it with a `MockClient`.
final fxHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

final fxApiProvider = Provider<FxApi>(
  (ref) => FxApi(client: ref.watch(fxHttpClientProvider), prefs: ref.watch(prefsProvider).raw),
);

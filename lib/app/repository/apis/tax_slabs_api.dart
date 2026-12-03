import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../mvvm/model/result.dart';
import '../../services/log_service.dart';
import '../../services/prefs_service.dart';
import '../tax_repository.dart';

/// Latest PTA/FBR slab table from the app's public GitHub repo.
///
/// PTA and FBR publish no machine-readable rates; the slabs change by SRO,
/// usually once a year in the budget. We keep `assets/data/tax_slabs.json`
/// current in the repo, and every installed app can pull it from there, so a
/// budget change needs no new release. A downloaded table is used only if it
/// passes [validate]; otherwise the app keeps what it had.
class TaxSlabsApi {
  TaxSlabsApi({
    required this._client,
    required this._prefs,
    DateTime Function()? now,
    this.timeout = const Duration(seconds: 10),
  }) : _now = now ?? DateTime.now;

  static const primaryUrl = 'https://raw.githubusercontent.com/H-umairr/approved-hei-/main/assets/data/tax_slabs.json';
  static const mirrorUrl = 'https://cdn.jsdelivr.net/gh/H-umairr/approved-hei-@main/assets/data/tax_slabs.json';

  static const keyJson = 'tax_slabs_json';
  static const keyCheckedAt = 'tax_slabs_checked_at';

  /// How often the app looks for new slabs on its own.
  static const checkEvery = Duration(hours: 24);

  final http.Client _client;
  final SharedPreferences _prefs;
  final DateTime Function() _now;
  final Duration timeout;

  /// The last downloaded table that passed [validate], if any.
  TaxCalculator? get stored {
    final raw = storedRaw;
    return raw == null ? null : validate(raw);
  }

  /// The stored JSON exactly as downloaded.
  String? get storedRaw => _prefs.getString(keyJson);

  /// When the app last reached the server (success or "no change").
  DateTime? get checkedAt => DateTime.tryParse(_prefs.getString(keyCheckedAt) ?? '');

  bool get due {
    final at = checkedAt;
    return at == null || _now().difference(at) >= checkEvery;
  }

  /// Downloads, validates and stores the table. Tries the mirror if the
  /// primary fails. Never throws.
  Future<Result<TaxCalculator>> fetch() async {
    Failure? last;
    for (final url in const [primaryUrl, mirrorUrl]) {
      try {
        final res = await _client.get(Uri.parse(url)).timeout(timeout);
        if (res.statusCode != 200) {
          last = Failure.server(res.statusCode);
          continue;
        }
        final body = utf8.decode(res.bodyBytes, allowMalformed: true);
        final calc = validate(body);
        if (calc == null) {
          LogService.log('tax slabs: downloaded table failed validation ($url)');
          last = const Failure.siteChanged('tax slabs failed validation');
          continue;
        }
        await _prefs.setString(keyJson, body);
        await _prefs.setString(keyCheckedAt, _now().toIso8601String());
        return Ok(calc);
      } on TimeoutException {
        last = const Failure.timeout();
      } on SocketException {
        last = const Failure.noInternet();
      } on http.ClientException {
        last = const Failure.noInternet();
      } on Object catch (e) {
        last = Failure.unknown('tax slabs: $e');
      }
    }
    return Err(last ?? const Failure.unknown('tax slabs'));
  }

  /// Parses [body] and returns a calculator only if the table is sane:
  /// slabs contiguous from $0 upward, the top slab open-ended, rates between
  /// 0 and 50 %, rupee amounts between 0 and 1,000,000, a known start date.
  static TaxCalculator? validate(String body) {
    try {
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) return null;
      final slabs = json['slabs'];
      if (slabs is! List || slabs.isEmpty || slabs.length > 20) return null;
      final calc = TaxRepository.parse(json);
      if (calc.effectiveFrom == null) return null;
      var floor = 0.0;
      for (var i = 0; i < calc.slabs.length; i++) {
        final s = calc.slabs[i];
        final last = i == calc.slabs.length - 1;
        if (s.minUsdExclusive != floor) return null;
        if (last != (s.maxUsdInclusive == null)) return null;
        if (!last && s.maxUsdInclusive! <= s.minUsdExclusive) return null;
        if (s.salesTaxRate < 0 || s.salesTaxRate > 0.5) return null;
        if (s.customsDutyRate < 0 || s.customsDutyRate > 0.5) return null;
        for (final rs in [s.regulatoryDuty, s.incomeTax, s.incomeTaxFeaturePhone, s.levy]) {
          if (rs < 0 || rs > 1000000) return null;
        }
        floor = s.maxUsdInclusive ?? floor;
      }
      if (calc.fallbackRate < 50 || calc.fallbackRate > 5000) return null;
      return calc;
    } on Object {
      return null;
    }
  }
}

/// Tests override this with a `MockClient`.
final taxSlabsHttpClientProvider = Provider<http.Client>((ref) {
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

final taxSlabsApiProvider = Provider<TaxSlabsApi>(
  (ref) => TaxSlabsApi(client: ref.watch(taxSlabsHttpClientProvider), prefs: ref.watch(prefsProvider).raw),
);

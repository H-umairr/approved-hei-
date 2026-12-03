import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mvvm/model/tax.dart';
import '../services/log_service.dart';
import 'apis/tax_slabs_api.dart';

/// Offline PTA/FBR mobile tax maths (spec §5.6).
///
///     CV       = usd × rate
///     Passport = RD + ST × (CV + RD) + levy
///     CNIC     = RD + CD + ST × (CV + RD + CD) + IT + levy,  CD = 4% × CV
///
/// CNIC non-filers pay income tax × [nonFilerIncomeTaxMultiplier] (provisional).
/// Only the final total and each displayed line are rounded to whole rupees.
class TaxCalculator {
  TaxCalculator(
    this.slabs, {
    this.effectiveFrom,
    this.source,
    this.fallbackRate = defaultFallbackRate,
    this.fallbackRateDate,
  }) : assert(slabs.isNotEmpty, 'at least one slab'),
       assert(slabs.last.maxUsdInclusive == null, 'top slab must be open-ended');

  final List<TaxSlab> slabs;

  /// When these slabs took effect (`effectiveFrom` in the JSON), if known.
  final DateTime? effectiveFrom;

  /// Where the figures come from (`source` in the JSON), if known.
  final String? source;

  /// PKR per US\$ bundled with the app (`fallbackRate` in the JSON), used when no live rate was ever fetched.
  final double fallbackRate;

  /// The day [fallbackRate] was taken (`fallbackRateDate` in the JSON).
  final DateTime? fallbackRateDate;

  /// Used when the JSON carries no `fallbackRate`.
  static const double defaultFallbackRate = 276.42;

  /// Provisional: one calculator doubles s.148 tax for non-filers, another source says filers get no discount.
  static const int nonFilerIncomeTaxMultiplier = 2;

  /// Upper bounds of every bounded slab, ascending: `[30, 100, 200, 350, 500, 700]`.
  List<double> get boundaries => [
    for (final s in slabs)
      if (s.maxUsdInclusive != null) s.maxUsdInclusive!,
  ];

  /// The slab for a value. Upper bounds are inclusive ($500 is in $350–500,
  /// $500.01 in $500–700). Values at or below zero fall in the first slab.
  TaxSlab slabFor(double usd) {
    for (final s in slabs) {
      final max = s.maxUsdInclusive;
      if (max == null || usd <= max) return s;
    }
    return slabs.last;
  }

  TaxBreakdown calculate({
    required double usd,
    required double rate,
    required TaxMode mode,
    bool featurePhone = false,
  }) {
    if (!usd.isFinite || usd < 0) throw ArgumentError.value(usd, 'usd', 'must be a finite value ≥ 0');
    if (!rate.isFinite || rate <= 0) throw ArgumentError.value(rate, 'rate', 'must be a finite value > 0');

    final slab = slabFor(usd);
    final cv = usd * rate;
    final rd = slab.regulatoryDuty.toDouble();
    final levy = slab.levy.toDouble();

    if (mode == TaxMode.passport) {
      final st = slab.salesTaxRate * (cv + rd);
      return TaxBreakdown(
        mode: mode,
        usd: usd,
        rate: rate,
        customsValuePkr: cv.round(),
        slab: slab,
        lines: [
          TaxLine(TaxLine.regulatoryDuty, slab.regulatoryDuty),
          TaxLine(TaxLine.salesTax, st.round()),
          TaxLine(TaxLine.levy, slab.levy, provisional: slab.levyProvisional),
        ],
        total: (rd + st + levy).round(),
      );
    }

    final cd = slab.customsDutyRate * cv;
    final st = slab.salesTaxRate * (cv + rd + cd);
    final featureRate = featurePhone && slab.incomeTaxFeaturePhone != slab.incomeTax;
    final nonFiler = mode == TaxMode.cnicNonFiler;
    final it =
        (featureRate ? slab.incomeTaxFeaturePhone : slab.incomeTax) * (nonFiler ? nonFilerIncomeTaxMultiplier : 1);

    return TaxBreakdown(
      mode: mode,
      usd: usd,
      rate: rate,
      customsValuePkr: cv.round(),
      slab: slab,
      lines: [
        TaxLine(TaxLine.regulatoryDuty, slab.regulatoryDuty),
        TaxLine(TaxLine.customsDuty, cd.round()),
        TaxLine(TaxLine.salesTax, st.round()),
        TaxLine(TaxLine.incomeTax, it, provisional: nonFiler || featureRate),
        TaxLine(TaxLine.levy, slab.levy, provisional: slab.levyProvisional),
      ],
      total: (rd + cd + st + it + levy).round(),
    );
  }

  /// If a higher slab boundary is within [within] USD above [usd], the boundary and how much more tax the next dollar costs.
  ///
  /// A value sitting exactly on a boundary counts (it is the last value before
  /// the jump). [extraPkr] is `total(boundary + 1) − total(boundary)`, e.g.
  /// about Rs 21,600 on a passport at the $500 line, where sales tax moves
  /// from 18% to 25% on the whole value.
  ({double boundaryUsd, int extraPkr})? cliffAhead({
    required double usd,
    required double rate,
    required TaxMode mode,
    double within = 25,
  }) {
    for (final b in boundaries) {
      if (b < usd) continue;
      if (b - usd > within) return null;
      final atLine = calculate(usd: b, rate: rate, mode: mode).total;
      final over = calculate(usd: b + 1, rate: rate, mode: mode).total;
      return (boundaryUsd: b, extraPkr: over - atLine);
    }
    return null;
  }
}

/// Loads the bundled slab table.
abstract final class TaxRepository {
  static const assetPath = 'assets/data/tax_slabs.json';

  static Future<TaxCalculator> load(AssetBundle bundle) async {
    final json = jsonDecode(await bundle.loadString(assetPath)) as Map<String, dynamic>;
    return parse(json);
  }

  /// Builds a calculator from the decoded JSON (slabs sorted by value).
  static TaxCalculator parse(Map<String, dynamic> json) {
    final slabs = [for (final s in json['slabs'] as List<dynamic>) TaxSlab.fromJson(s as Map<String, dynamic>)]
      ..sort((a, b) => a.minUsdExclusive.compareTo(b.minUsdExclusive));
    final effective = json['effectiveFrom'] as String?;
    final rateDate = json['fallbackRateDate'] as String?;
    return TaxCalculator(
      slabs,
      effectiveFrom: effective == null ? null : DateTime.tryParse(effective),
      source: json['source'] as String?,
      fallbackRate: (json['fallbackRate'] as num?)?.toDouble() ?? TaxCalculator.defaultFallbackRate,
      fallbackRateDate: rateDate == null ? null : DateTime.tryParse(rateDate),
    );
  }
}

/// What a rates refresh found.
enum SlabsRefresh {
  /// A newer or corrected table was downloaded and is now in use.
  updated,

  /// The server has the same table the app already uses.
  same,

  /// The server could not be reached, or sent a table that failed checks.
  failed,
}

/// True only in the real app (main.dart): look for new slabs once a day on
/// start. Tests leave it off so nothing touches the network on its own.
final autoCheckTaxSlabsProvider = Provider<bool>((ref) => false);

/// The slab table in use: the downloaded one (so a budget change needs no app
/// update), unless the bundled table is newer.
class TaxTableNotifier extends AsyncNotifier<TaxCalculator> {
  late TaxCalculator _bundled;
  late String _bundledRaw;
  String? _activeRaw;
  bool _checking = false;

  @override
  Future<TaxCalculator> build() async {
    _bundledRaw = await rootBundle.loadString(TaxRepository.assetPath);
    _bundled = TaxRepository.parse(jsonDecode(_bundledRaw) as Map<String, dynamic>);
    final api = _api;
    final picked = _pick(api);
    if (api != null && ref.read(autoCheckTaxSlabsProvider) && api.due) unawaited(refresh());
    return picked;
  }

  TaxSlabsApi? get _api {
    try {
      return ref.read(taxSlabsApiProvider);
    } on Object {
      return null; // No prefs (some unit tests): bundled only.
    }
  }

  TaxCalculator _pick(TaxSlabsApi? api) {
    final raw = api?.storedRaw;
    final stored = raw == null ? null : TaxSlabsApi.validate(raw);
    final bundledFrom = _bundled.effectiveFrom;
    if (stored != null && (bundledFrom == null || !bundledFrom.isAfter(stored.effectiveFrom!))) {
      _activeRaw = raw;
      return stored;
    }
    _activeRaw = _bundledRaw;
    return _bundled;
  }

  /// Where the table in use came from.
  bool get usingDownloaded => _activeRaw != null && _activeRaw != _bundledRaw;

  /// When the app last reached the rates server, if ever.
  DateTime? get checkedAt => _api?.checkedAt;

  /// Downloads the latest table. Never throws.
  Future<SlabsRefresh> refresh() async {
    final api = _api;
    if (api == null || _checking) return SlabsRefresh.failed;
    _checking = true;
    try {
      await future;
      final before = _activeRaw;
      final result = await api.fetch();
      if (!result.isOk) return SlabsRefresh.failed;
      final next = _pick(api);
      if (_same(before, _activeRaw)) return SlabsRefresh.same;
      state = AsyncData(next);
      return SlabsRefresh.updated;
    } on Object catch (e) {
      LogService.log('tax slabs refresh: $e');
      return SlabsRefresh.failed;
    } finally {
      _checking = false;
    }
  }

  static bool _same(String? a, String? b) {
    if (a == null || b == null) return a == b;
    try {
      return jsonEncode(jsonDecode(a)) == jsonEncode(jsonDecode(b));
    } on Object {
      return a == b;
    }
  }
}

/// The slab table in use (see [TaxTableNotifier]).
final taxCalculatorProvider = AsyncNotifierProvider<TaxTableNotifier, TaxCalculator>(TaxTableNotifier.new);

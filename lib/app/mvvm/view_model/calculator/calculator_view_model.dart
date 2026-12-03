import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../repository/apis/fx_api.dart';
import '../../../repository/phones_repository.dart';
import '../../../repository/tax_repository.dart';
import '../../../services/haptic_service.dart';
import '../../../services/sound_service.dart';
import '../../model/phone.dart';
import '../../model/tax.dart';
import 'fx_rate_view_model.dart';

/// What the calculator opened with (`/calculator?usd=&phone=`).
@immutable
class CalculatorArgs {
  const CalculatorArgs({this.usd, this.phoneId});
  final double? usd;
  final String? phoneId;

  @override
  bool operator ==(Object other) => other is CalculatorArgs && other.usd == usd && other.phoneId == phoneId;

  @override
  int get hashCode => Object.hash(usd, phoneId);
}

/// The $500 line warning (spec §5.6): the value sits within [CliffTip.window] of it.
@immutable
class CliffTip {
  const CliffTip({required this.lineUsd, required this.distanceUsd, required this.jumpPkr, required this.above});

  /// Where sales tax goes from 18% to 25% on the whole value.
  static const double line = 500;
  static const double window = 40;

  final double lineUsd;

  /// How far the value is from the line, in US$ (always ≥ 0).
  final double distanceUsd;

  /// Below: how much more the next dollar over the line costs.
  /// Above: how much more this value costs than a phone valued exactly at the line.
  final int jumpPkr;

  /// True when the value is already over the line.
  final bool above;
}

@immutable
class CalculatorState {
  CalculatorState({
    required this.calculator,
    required this.mode,
    required this.usd,
    required this.rate,
    this.phone,
    this.featurePhone = false,
    this.catalog,
  }) : breakdowns = {
         for (final m in TaxMode.values)
           m: calculator.calculate(usd: usd, rate: rate.pkrPerUsd, mode: m, featurePhone: featurePhone),
       };

  /// Slider range (spec §5.6). The number field accepts values outside it.
  static const double minUsd = 10;
  static const double maxUsd = 2000;

  final TaxCalculator calculator;
  final TaxMode mode;

  /// FBR customs value in US$.
  final double usd;
  final FxRate rate;

  /// The model the value came from; null for a value set by hand.
  final Phone? phone;

  /// Button phone: lower income tax in the lowest slab (provisional).
  final bool featurePhone;

  /// The phone list for the model picker; null if it failed to load.
  final PhoneCatalog? catalog;

  /// All three modes at the current value and rate.
  final Map<TaxMode, TaxBreakdown> breakdowns;

  TaxBreakdown get breakdown => breakdowns[mode]!;

  /// Index of the value's slab; changes exactly when a boundary is crossed.
  int get slabIndex => calculator.slabs.indexOf(breakdown.slab);

  /// The $500 tip, or null when the value is not within $40 of the line.
  CliffTip? get cliff {
    const line = CliffTip.line;
    if ((usd - line).abs() > CliffTip.window) return null;
    final r = rate.pkrPerUsd;
    final calc = calculator;
    if (usd <= line) {
      final ahead = calc.cliffAhead(usd: usd, rate: r, mode: mode, within: CliffTip.window);
      if (ahead == null || ahead.boundaryUsd != line) return null;
      return CliffTip(lineUsd: line, distanceUsd: line - usd, jumpPkr: ahead.extraPkr, above: false);
    }
    final atLine = calc.calculate(usd: line, rate: r, mode: mode, featurePhone: featurePhone).total;
    return CliffTip(lineUsd: line, distanceUsd: usd - line, jumpPkr: breakdown.total - atLine, above: true);
  }

  CalculatorState copyWith({
    TaxCalculator? calculator,
    TaxMode? mode,
    double? usd,
    FxRate? rate,
    Phone? phone,
    bool clearPhone = false,
    bool? featurePhone,
  }) => CalculatorState(
    calculator: calculator ?? this.calculator,
    mode: mode ?? this.mode,
    usd: usd ?? this.usd,
    rate: rate ?? this.rate,
    phone: clearPhone ? null : (phone ?? this.phone),
    featurePhone: featurePhone ?? this.featurePhone,
    catalog: catalog,
  );
}

/// Offline tax calculator (spec §5.6).
class CalculatorViewModel extends AsyncNotifier<CalculatorState> {
  CalculatorViewModel(this.args);

  final CalculatorArgs args;

  /// Opening value when the route carries neither a value nor a phone.
  static const double defaultUsd = 350;

  @override
  Future<CalculatorState> build() async {
    // Read, not watch: new slabs swap in below without resetting the user's value.
    final calc = await ref.read(taxCalculatorProvider.future);
    final rate = await ref.read(fxRateProvider.future);
    ref.listen<AsyncValue<TaxCalculator>>(taxCalculatorProvider, (_, next) {
      final c = next.value;
      final s = state.value;
      if (c != null && s != null && !identical(c, s.calculator)) state = AsyncData(s.copyWith(calculator: c));
    });
    ref.listen<AsyncValue<FxRate>>(fxRateProvider, (_, next) {
      final r = next.value;
      final s = state.value;
      if (r != null && s != null && r != s.rate) state = AsyncData(s.copyWith(rate: r));
    });

    final catalog = (await ref.read(phonesRepositoryProvider).load()).valueOrNull;
    final phone = args.phoneId == null ? null : catalog?.byId(args.phoneId!);
    final usd = phone?.usd ?? _sane(args.usd) ?? defaultUsd;
    return CalculatorState(
      calculator: calc,
      mode: TaxMode.passport,
      usd: usd,
      rate: rate,
      phone: phone,
      featurePhone: phone?.featurePhone ?? false,
      catalog: catalog,
    );
  }

  static double? _sane(double? v) => v != null && v.isFinite && v > 0 ? v : null;

  CalculatorState? get _s => state.value;

  void setMode(TaxMode mode) {
    final s = _s;
    if (s == null || s.mode == mode) return;
    state = AsyncData(s.copyWith(mode: mode));
  }

  /// A value set by hand (slider or number field); drops the picked model.
  /// Crossing a slab boundary ticks (selection haptic + soft tap sound).
  void setUsd(double usd) {
    final s = _s;
    if (s == null || !usd.isFinite || usd <= 0) return;
    final rounded = (usd * 100).roundToDouble() / 100;
    if (rounded == s.usd && s.phone == null) return;
    final next = s.copyWith(usd: rounded, clearPhone: true, featurePhone: rounded <= 30 && s.featurePhone);
    if (next.slabIndex != s.slabIndex) {
      HapticService.selection();
      SoundService.play(Sfx.tap);
    }
    state = AsyncData(next);
  }

  void pickPhone(Phone phone) {
    final s = _s;
    if (s == null) return;
    HapticService.selection();
    state = AsyncData(s.copyWith(phone: phone, usd: phone.usd, featurePhone: phone.featurePhone));
  }

  void clearPhone() {
    final s = _s;
    if (s == null || s.phone == null) return;
    state = AsyncData(s.copyWith(clearPhone: true));
  }

  void setFeaturePhone(bool on) {
    final s = _s;
    if (s == null) return;
    state = AsyncData(s.copyWith(featurePhone: on));
  }

  /// Phones for the model picker.
  List<Phone> searchPhones(String query) => _s?.catalog?.search(query) ?? const [];

  Future<void> setRate(double? rate) => ref.read(fxRateProvider.notifier).setOverride(rate);

  /// The header's refresh button: today's dollar rate and the latest slabs.
  /// Returns the message to show. Never throws.
  Future<RatesRefresh> refreshRates() async {
    final tax = ref.read(taxCalculatorProvider.notifier);
    final fx = ref.read(fxRateProvider.notifier);
    final slabsF = tax.refresh();
    final fxF = fx.refresh().then((_) => true, onError: (_) => false);
    final slabs = await slabsF;
    await fxF;
    final rate = (await ref.read(fxRateProvider.future));
    final calc = await ref.read(taxCalculatorProvider.future);
    return RatesRefresh(slabs: slabs, rate: rate, effectiveFrom: calc.effectiveFrom);
  }
}

/// What the rates refresh found, with the message for the snackbar.
@immutable
class RatesRefresh {
  const RatesRefresh({required this.slabs, required this.rate, this.effectiveFrom});

  final SlabsRefresh slabs;
  final FxRate rate;
  final DateTime? effectiveFrom;

  bool get dollarLive => rate.source == FxSource.live || rate.source == FxSource.manual;

  bool get ok => slabs != SlabsRefresh.failed && dollarLive;

  String get message {
    final dollar = 'Dollar Rs ${rate.pkrPerUsd.toStringAsFixed(2)}';
    final own = rate.source == FxSource.manual ? ' (aap ka rate)' : '';
    return switch (slabs) {
      SlabsRefresh.updated => 'Naye tax rates aa gaye · ${fiscalYearLabel(effectiveFrom)} · $dollar$own',
      SlabsRefresh.same when dollarLive => 'Rates bilkul latest hain · $dollar$own',
      SlabsRefresh.same => 'Tax rates latest hain, dollar rate nahi mila',
      SlabsRefresh.failed when dollarLive => '$dollar$own · tax table abhi nahi mila',
      SlabsRefresh.failed => 'Internet nahi mila. Purane rates se hisaab ho raha hai.',
    };
  }
}

/// "FY 2026-27" for slabs that start in July 2026 (Pakistan's fiscal year).
String fiscalYearLabel(DateTime? from) {
  if (from == null) return 'FY slabs';
  final y = from.month >= 7 ? from.year : from.year - 1;
  return 'FY $y-${((y + 1) % 100).toString().padLeft(2, '0')}';
}

final calculatorViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<CalculatorViewModel, CalculatorState, CalculatorArgs>(CalculatorViewModel.new);

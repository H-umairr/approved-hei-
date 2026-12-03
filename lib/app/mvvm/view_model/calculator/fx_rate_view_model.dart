import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../repository/apis/fx_api.dart';
import '../../../repository/tax_repository.dart';

/// Today's USD→PKR rate, shared by the calculator and the phones list.
/// Never fails: offline it falls back to the stored or bundled rate.
class FxRateViewModel extends AsyncNotifier<FxRate> {
  @override
  Future<FxRate> build() => _load();

  Future<FxRate> _load({bool force = false}) async {
    final calc = await ref.watch(taxCalculatorProvider.future);
    final bundled = FxRate(pkrPerUsd: calc.fallbackRate, source: FxSource.bundled, date: calc.fallbackRateDate);
    final result = await ref
        .read(fxApiProvider)
        .current(bundledRate: calc.fallbackRate, bundledDate: calc.fallbackRateDate, force: force);
    return result.valueOrNull ?? bundled;
  }

  /// Fetches again even if today's rate is cached.
  Future<void> refresh() async {
    final rate = await _load(force: true);
    state = AsyncData(rate);
  }

  /// Uses the user's own rate (Rs per US$), or with null goes back to the live rate.
  Future<void> setOverride(double? rate) async {
    await ref.read(fxApiProvider).setOverride(rate);
    state = AsyncData(await _load());
  }
}

final fxRateProvider = AsyncNotifierProvider<FxRateViewModel, FxRate>(FxRateViewModel.new);

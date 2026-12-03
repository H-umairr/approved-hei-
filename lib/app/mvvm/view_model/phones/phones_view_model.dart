import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../repository/apis/fx_api.dart';
import '../../../repository/phones_repository.dart';
import '../../../repository/tax_repository.dart';
import '../../model/phone.dart';
import '../../model/result.dart';
import '../../model/tax.dart';
import '../calculator/fx_rate_view_model.dart';

/// A phone with its tax in all three modes at the current rate.
@immutable
class PhoneQuote {
  PhoneQuote(this.phone, TaxCalculator calc, double rate)
    : breakdowns = {
        for (final m in TaxMode.values)
          m: calc.calculate(usd: phone.usd, rate: rate, mode: m, featurePhone: phone.featurePhone),
      };

  final Phone phone;
  final Map<TaxMode, TaxBreakdown> breakdowns;

  int get passport => breakdowns[TaxMode.passport]!.total;
  int get cnic => breakdowns[TaxMode.cnicFiler]!.total;
  int get nonFiler => breakdowns[TaxMode.cnicNonFiler]!.total;
}

@immutable
class PhonesState {
  PhonesState({
    required this.catalog,
    required this.calculator,
    required this.rate,
    this.query = '',
    this.brand,
    Map<String, PhoneQuote>? quotes,
  }) : quotes = quotes ?? {for (final p in catalog.phones) p.id: PhoneQuote(p, calculator, rate.pkrPerUsd)} {
    results = [for (final p in catalog.search(query, brand: brand)) this.quotes[p.id]!];
  }

  final PhoneCatalog catalog;
  final TaxCalculator calculator;
  final FxRate rate;
  final String query;

  /// Selected brand chip; null = all.
  final String? brand;

  /// Every phone's quote by id.
  final Map<String, PhoneQuote> quotes;

  /// Phones matching [query] and [brand], in list order.
  late final List<PhoneQuote> results;

  bool get filtering => query.trim().isNotEmpty || brand != null;

  PhonesState copyWith({String? query, String? brand, bool clearBrand = false, FxRate? rate}) => PhonesState(
    catalog: catalog,
    calculator: calculator,
    rate: rate ?? this.rate,
    query: query ?? this.query,
    brand: clearBrand ? null : (brand ?? this.brand),
    quotes: rate == null || rate.pkrPerUsd == this.rate.pkrPerUsd ? quotes : null,
  );
}

/// Phones tab (spec §5.7): search, brand filter, tax per model at today's rate.
class PhonesViewModel extends AsyncNotifier<PhonesState> {
  @override
  Future<PhonesState> build() async {
    final catalog = switch (await ref.read(phonesRepositoryProvider).load()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };
    final calc = await ref.watch(taxCalculatorProvider.future);
    final rate = await ref.read(fxRateProvider.future);
    ref.listen<AsyncValue<FxRate>>(fxRateProvider, (_, next) {
      final r = next.value;
      final s = state.value;
      if (r != null && s != null && r != s.rate) state = AsyncData(s.copyWith(rate: r));
    });
    return PhonesState(catalog: catalog, calculator: calc, rate: rate);
  }

  void setQuery(String query) {
    final s = state.value;
    if (s == null || s.query == query) return;
    state = AsyncData(s.copyWith(query: query));
  }

  /// Selects [brand], or all brands with null. Tapping the selected brand clears it.
  void setBrand(String? brand) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(brand == null || brand == s.brand ? s.copyWith(clearBrand: true) : s.copyWith(brand: brand));
  }

  void clearFilters() {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(s.copyWith(query: '', clearBrand: true));
  }

  void retry() => ref.invalidateSelf();
}

final phonesViewModelProvider = AsyncNotifierProvider<PhonesViewModel, PhonesState>(PhonesViewModel.new);

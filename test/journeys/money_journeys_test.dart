import 'package:approved_hai/app/config/app_routes.dart';

import 'dart:convert';
import 'dart:io';

import 'package:approved_hai/app/mvvm/model/tax.dart';
import 'package:approved_hai/app/repository/apis/tax_slabs_api.dart';

import 'harness.dart';

/// Spec §9.3 journeys 5–7: the offline calculator at the live rate (276.42).
void main() {
  Future<void> openCalculator(Journey j, WidgetTester t, {required String usd}) async {
    await j.push(t, AppRoutes.calculator);
    await t.enterText(find.byKey(const Key('usdField')), usd);
    await j.settle(t, 12);
  }

  Future<void> mode(Journey j, WidgetTester t, TaxMode m) async {
    await t.tap(find.text(m.label).first);
    await j.settle(t, 12);
  }

  Finder total(String rupees) => find.descendant(of: find.byKey(const Key('totalCard')), matching: find.text(rupees));

  testWidgets('J5 overseas Pakistani: iPhone 16 Pro passport vs CNIC match the golden values', (t) async {
    final j = Journey();
    await j.boot(t);
    await openCalculator(j, t, usd: '878');
    await mode(j, t, TaxMode.passport);
    expect(total('Rs 98,674'), findsOneWidget);
    await mode(j, t, TaxMode.cnicFiler);
    expect(total('Rs 122,309'), findsOneWidget);
    await mode(j, t, TaxMode.cnicNonFiler);
    expect(total('Rs 133,809'), findsOneWidget);
  });

  testWidgets(r'J6 student: a $95 phone lands in the $30–100 slab', (t) async {
    final j = Journey();
    await j.boot(t);
    await openCalculator(j, t, usd: '95');
    await mode(j, t, TaxMode.passport);
    // RD 2,400 + 18% × (95 × 276.42 + 2,400) + levy 200 ≈ 7,759.
    expect(total('Rs 7,759'), findsOneWidget);
  });

  testWidgets(r'J7 buyer near $500: the cliff tip shows at $498 and $505, not at $300', (t) async {
    final j = Journey();
    await j.boot(t);
    await openCalculator(j, t, usd: '498');
    expect(find.byKey(const Key('cliffTip')), findsOneWidget);
    await t.enterText(find.byKey(const Key('usdField')), '505');
    await j.settle(t, 8);
    expect(find.byKey(const Key('cliffTip')), findsOneWidget);
    await t.enterText(find.byKey(const Key('usdField')), '300');
    await j.settle(t, 8);
    expect(find.byKey(const Key('cliffTip')), findsNothing);
  });

  testWidgets('J31 budget day: Rates refresh pulls the new FY table, the total updates, the value stays', (t) async {
    final j = Journey();
    // Next year's table: RD in the $30–100 slab goes 2,400 → 3,000.
    final next = jsonDecode(File('assets/data/tax_slabs.json').readAsStringSync()) as Map<String, dynamic>;
    next['effectiveFrom'] = '2027-07-01';
    (next['slabs'] as List)[1]['regulatoryDuty'] = 3000;
    await j.boot(t);
    await openCalculator(j, t, usd: '95');
    await mode(j, t, TaxMode.passport);
    expect(total('Rs 7,759'), findsOneWidget);
    expect(find.textContaining('FY 2026-27'), findsOneWidget);

    // Server down: the old table stays, the dollar rate still refreshes.
    await j.tapKey(t, 'ratesRefresh', frames: 12);
    expect(find.textContaining('tax table abhi nahi mila'), findsOneWidget);
    expect(total('Rs 7,759'), findsOneWidget);
    await j.settle(t, 30);

    // Budget published: 3,000 + 18% × (95 × 276.42 + 3,000) + 200 ≈ 8,467.
    j.slabsJson = jsonEncode(next);
    await j.tapKey(t, 'ratesRefresh', frames: 12);
    expect(find.textContaining('Naye tax rates aa gaye · FY 2027-28'), findsOneWidget);
    expect(total('Rs 8,467'), findsOneWidget);
    expect(find.textContaining('FY 2027-28'), findsWidgets);
    expect(j.prefs.raw.getString(TaxSlabsApi.keyJson), isNotNull);
    await j.settle(t, 30);

    // Same table again → "latest".
    await j.tapKey(t, 'ratesRefresh', frames: 12);
    expect(find.textContaining('Rates bilkul latest hain'), findsOneWidget);
    expect(j.slabsRequests.first.host, 'raw.githubusercontent.com');
  });

  testWidgets('J32 tampered table: a slab gap is rejected and the calculator keeps the bundled table', (t) async {
    final j = Journey();
    final bad = jsonDecode(File('assets/data/tax_slabs.json').readAsStringSync()) as Map<String, dynamic>;
    bad['effectiveFrom'] = '2027-07-01';
    (bad['slabs'] as List)[1]['minUsdExclusive'] = 40;
    j.slabsJson = jsonEncode(bad);
    await j.boot(t);
    await openCalculator(j, t, usd: '95');
    await mode(j, t, TaxMode.passport);
    await j.tapKey(t, 'ratesRefresh', frames: 12);
    expect(find.textContaining('tax table abhi nahi mila'), findsOneWidget);
    expect(total('Rs 7,759'), findsOneWidget);
    expect(j.prefs.raw.getString(TaxSlabsApi.keyJson), isNull);
    // Tried GitHub, then the jsDelivr mirror.
    expect(j.slabsRequests.map((u) => u.host), ['raw.githubusercontent.com', 'cdn.jsdelivr.net']);
  });
}

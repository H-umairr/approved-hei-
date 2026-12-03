import 'dart:convert';
import 'dart:io';

import 'package:approved_hai/app/repository/apis/tax_slabs_api.dart';
import 'package:approved_hai/app/repository/tax_repository.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> bundled() =>
    jsonDecode(File('assets/data/tax_slabs.json').readAsStringSync()) as Map<String, dynamic>;

String table(void Function(Map<String, dynamic> j) edit) {
  final j = bundled();
  edit(j);
  return jsonEncode(j);
}

List<dynamic> slabs(Map<String, dynamic> j) => j['slabs'] as List<dynamic>;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('validate', () {
    test('accepts the bundled table', () {
      final calc = TaxSlabsApi.validate(jsonEncode(bundled()));
      expect(calc, isNotNull);
      expect(calc!.effectiveFrom, DateTime(2026, 7, 1));
    });

    final broken = <String, void Function(Map<String, dynamic>)>{
      'gap between slabs': (j) => slabs(j)[1]['minUsdExclusive'] = 40,
      'closed top slab': (j) => slabs(j).last['maxUsdInclusive'] = 5000,
      'open middle slab': (j) => slabs(j)[0]['maxUsdInclusive'] = null,
      'sales tax over 50%': (j) => slabs(j)[0]['salesTaxRate'] = 1.8,
      'negative duty': (j) => slabs(j)[2]['regulatoryDuty'] = -1,
      'absurd income tax': (j) => slabs(j)[2]['incomeTax'] = 5000000,
      'no start date': (j) => j.remove('effectiveFrom'),
      'silly dollar rate': (j) => j['fallbackRate'] = 2.76,
      'no slabs': (j) => j['slabs'] = <dynamic>[],
    };
    for (final e in broken.entries) {
      test('rejects ${e.key}', () => expect(TaxSlabsApi.validate(table(e.value)), isNull));
    }
    test('rejects non-JSON and HTML error pages', () {
      expect(TaxSlabsApi.validate('<html>404</html>'), isNull);
      expect(TaxSlabsApi.validate('[1,2]'), isNull);
    });
  });

  group('fetch', () {
    late SharedPreferences prefs;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('falls back to the mirror and stores the table', () async {
      final hosts = <String>[];
      final api = TaxSlabsApi(
        client: MockClient((r) async {
          hosts.add(r.url.host);
          return r.url.host.contains('github') ? http.Response('x', 500) : http.Response(jsonEncode(bundled()), 200);
        }),
        prefs: prefs,
        now: () => DateTime(2026, 12, 3),
      );
      expect(api.due, isTrue);
      final r = await api.fetch();
      expect(r.isOk, isTrue);
      expect(hosts, ['raw.githubusercontent.com', 'cdn.jsdelivr.net']);
      expect(api.stored, isNotNull);
      expect(api.checkedAt, DateTime(2026, 12, 3));
      expect(api.due, isFalse);
    });

    test('offline: Err, nothing stored', () async {
      final api = TaxSlabsApi(client: MockClient((_) async => throw http.ClientException('no route')), prefs: prefs);
      final r = await api.fetch();
      expect(r.isOk, isFalse);
      expect(api.storedRaw, isNull);
    });
  });

  group('TaxTableNotifier', () {
    Future<ProviderContainer> container(Map<String, Object> prefsValues, {String? serve}) async {
      SharedPreferences.setMockInitialValues(prefsValues);
      final prefs = PrefsService(await SharedPreferences.getInstance());
      final c = ProviderContainer(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          taxSlabsHttpClientProvider.overrideWithValue(
            MockClient((_) async => serve == null ? http.Response('', 503) : http.Response(serve, 200)),
          ),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test('uses a downloaded table that is as new or newer than the bundled one', () async {
      final newer = table((j) {
        j['effectiveFrom'] = '2027-07-01';
        slabs(j)[1]['regulatoryDuty'] = 3000;
      });
      final c = await container({TaxSlabsApi.keyJson: newer});
      final calc = await c.read(taxCalculatorProvider.future);
      expect(calc.effectiveFrom, DateTime(2027, 7, 1));
      expect(c.read(taxCalculatorProvider.notifier).usingDownloaded, isTrue);
    });

    test('ignores a stored table older than the bundled one (app was updated)', () async {
      final older = table((j) => j['effectiveFrom'] = '2025-07-01');
      final c = await container({TaxSlabsApi.keyJson: older});
      final calc = await c.read(taxCalculatorProvider.future);
      expect(calc.effectiveFrom, DateTime(2026, 7, 1));
      expect(c.read(taxCalculatorProvider.notifier).usingDownloaded, isFalse);
    });

    test('refresh: same table → same; newer → updated; down → failed', () async {
      final c = await container({}, serve: jsonEncode(bundled()));
      await c.read(taxCalculatorProvider.future);
      expect(await c.read(taxCalculatorProvider.notifier).refresh(), SlabsRefresh.same);

      final c2 = await container({}, serve: table((j) => j['effectiveFrom'] = '2027-07-01'));
      await c2.read(taxCalculatorProvider.future);
      expect(await c2.read(taxCalculatorProvider.notifier).refresh(), SlabsRefresh.updated);
      expect(c2.read(taxCalculatorProvider).value!.effectiveFrom, DateTime(2027, 7, 1));

      final c3 = await container({});
      await c3.read(taxCalculatorProvider.future);
      expect(await c3.read(taxCalculatorProvider.notifier).refresh(), SlabsRefresh.failed);
    });

    test('without prefs (no app shell) it still loads the bundled table', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect((await c.read(taxCalculatorProvider.future)).effectiveFrom, DateTime(2026, 7, 1));
    });
  });
}

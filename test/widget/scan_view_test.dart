import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:approved_hai/app/mvvm/view/scan/scan_view.dart';
import 'package:approved_hai/app/mvvm/view/scan/scan_widgets.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_scan_source.dart';
import '../helpers/pump_app.dart';

String withCheck(String fourteen) {
  for (var d = 0; d <= 9; d++) {
    if (Imei.isValid('$fourteen$d')) return '$fourteen$d';
  }
  throw StateError('no check digit');
}

void main() {
  final a = withCheck('35693803564380');
  final b = withCheck('35693803564381');

  /// Pumps a home page that pushes the scanner and keeps what it pops.
  Future<List<List<String>?>> open(WidgetTester tester, FakeScanSourceFactory fake, {bool batch = false}) async {
    HapticService.enabled = false;
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final results = <List<String>?>[];
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async =>
                    results.add(await context.push<List<String>>(batch ? '${AppRoutes.scan}?batch=1' : AppRoutes.scan)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.scan,
          builder: (_, s) => ScanView(batch: s.uri.queryParameters['batch'] == '1'),
        ),
      ],
    );
    final prefs = await testPrefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
          imeiScanSourceFactoryProvider.overrideWithValue(fake),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light(),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    return results;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      // Futures created outside the fake clock (stream cancel/close) resume
      // only when the real event loop turns.
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  testWidgets('a detection pops in as an IMEI 1 chip and Check pops the list', (tester) async {
    final fake = FakeScanSourceFactory();
    final results = await open(tester, fake);

    expect(fake.created, hasLength(1));
    expect(fake.last!.kind, ScanSourceKind.barcode);
    expect(find.byKey(const ValueKey('fake-preview-barcode')), findsOneWidget);
    expect(find.text('Dabbe ka barcode frame mein laayein.'), findsOneWidget);

    fake.last!.emit(
      ImeiDetection(a, bounds: const Rect.fromLTWH(100, 400, 600, 120), imageSize: const Size(1080, 1920)),
    );
    await settle(tester);
    expect(find.text('IMEI 1'), findsOneWidget);
    expect(find.text(Imei.format(a)), findsOneWidget);

    // The same IMEI again does not add a second chip; a new one becomes IMEI 2.
    fake.last!.emit(ImeiDetection(a));
    fake.last!.emit(ImeiDetection(b, slot: 2));
    await settle(tester);
    expect(find.text('IMEI 2'), findsOneWidget);

    // Deselect IMEI 2, then check.
    await tester.tap(find.text(Imei.format(b)));
    await settle(tester);
    await tester.tap(find.text('Check karein'));
    await settle(tester);

    expect(results, [
      [a],
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('tapping the preview focuses there and shows the focus ring', (tester) async {
    final fake = FakeScanSourceFactory();
    await open(tester, fake);
    await settle(tester);
    final gestures = find.byKey(const ValueKey('scan-gestures'));
    expect(gestures, findsOneWidget);
    final box = tester.getRect(gestures);
    // Left of the guide's hint text, mid-screen.
    await tester.tapAt(Offset(box.left + 12, box.center.dy));
    await settle(tester);
    expect(fake.last!.focusPoints, hasLength(1));
    expect(find.byType(FocusRing), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('denied camera shows the card and manual entry still works', (tester) async {
    final fake = FakeScanSourceFactory(granted: false);
    final results = await open(tester, fake);

    expect(fake.created, isEmpty);
    expect(find.text('IMEI scan karne ke liye camera chahiye'), findsOneWidget);

    await tester.tap(find.text('Settings kholein'));
    await settle(tester);
    expect(fake.settingsOpened, 1);

    final field = find.byKey(const ValueKey('scan-manual-field'));
    await tester.enterText(field, '35693803564380');
    await settle(tester);
    expect(find.text('15 digit chahiye (14/15)'), findsOneWidget);

    // Invalid: stays on screen.
    await tester.tap(find.text('Check karein').last);
    await settle(tester);
    expect(results, isEmpty);

    await tester.enterText(field, a);
    await settle(tester);
    expect(find.text('Valid IMEI'), findsOneWidget);
    await tester.tap(find.text('Check karein').first);
    await settle(tester);
    expect(results, [
      [a],
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('torch toggles on the live source', (tester) async {
    final fake = FakeScanSourceFactory();
    await open(tester, fake);

    final torch = find.byKey(const ValueKey('scan-torch'));
    expect(find.bySemanticsLabel('Torch jalayein'), findsOneWidget);
    await tester.tap(torch);
    await settle(tester);
    expect(fake.last!.torchOn, isTrue);
    expect(find.bySemanticsLabel('Torch band karein'), findsOneWidget);

    await tester.tap(torch);
    await settle(tester);
    expect(fake.last!.torchOn, isFalse);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('switching to Text disposes the barcode owner first', (tester) async {
    final fake = FakeScanSourceFactory();
    await open(tester, fake);
    await tester.tap(find.text('Text'));
    await settle(tester);
    expect(fake.created.map((s) => s.kind), [ScanSourceKind.barcode, ScanSourceKind.text]);
    expect(fake.created.first.disposed, isTrue);
    expect(find.text('IMEI wale number frame mein laayein.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('batch mode counts scans and Done returns all of them', (tester) async {
    final fake = FakeScanSourceFactory();
    final results = await open(tester, fake, batch: true);
    fake.last!.emit(ImeiDetection(a));
    fake.last!.emit(ImeiDetection(b));
    fake.last!.emit(ImeiDetection(a));
    await settle(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('IMEI scan hue'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await settle(tester);
    expect(results, [
      [a, b],
    ]);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('gallery always confirms, even with nothing found', (tester) async {
    final fake = FakeScanSourceFactory(picked: '/tmp/x.png');
    await open(tester, fake);
    await tester.tap(find.text('Gallery'));
    await settle(tester);
    expect(find.text('Is tasveer mein IMEI nahi mila'), findsOneWidget);
    await tester.tap(find.text('Band karein'));
    await settle(tester);

    fake.analysis = [ImeiDetection(a, slot: 1)];
    await tester.tap(find.text('Gallery'));
    await settle(tester);
    expect(find.text('Tasveer se IMEI'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });
}

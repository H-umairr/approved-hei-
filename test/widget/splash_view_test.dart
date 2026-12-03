import 'package:approved_hai/app/app_widget.dart';
import 'package:approved_hai/app/custom_widgets/animations/sonar_rings.dart';
import 'package:approved_hai/app/custom_widgets/mascot/billo.dart';
import 'package:approved_hai/app/mvvm/view/home/home_view.dart';
import 'package:approved_hai/app/mvvm/view/splash/splash_view.dart';
import 'package:approved_hai/app/mvvm/view/welcome/welcome_view.dart';
import 'package:approved_hai/app/repository/localdb/app_database.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  setUp(() {
    HapticService.enabled = false;
    SoundService.enabled = false;
    SplashView.floor = const Duration(milliseconds: 1500);
    rootBundle.clear();
  });

  Future<void> boot(
    WidgetTester tester,
    PrefsService prefs, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    if (reduceMotion) {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
    }
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
        ],
        child: const ApprovedHaiApp(),
      ),
    );
  }

  /// Lets the real-async bootstrap (asset + db reads) finish while moving the
  /// fake clock by [step] each round.
  Future<void> settleBoot(
    WidgetTester tester, {
    int rounds = 4,
    Duration step = const Duration(milliseconds: 100),
  }) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(step);
    }
  }

  testWidgets('frame one paints the native launch mark (Billo): 192 pt, exact screen centre', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}));
    final mark = find.byType(SplashMark);
    expect(mark, findsOneWidget);
    final rect = tester.getRect(mark);
    expect(rect.size, const Size.square(SplashView.markSize));
    expect((rect.center - const Offset(390 / 2, 844 / 2)).distance, lessThan(0.5));
    // Billo springs out of the same spot, so nothing jumps.
    await tester.pump(const Duration(milliseconds: 900));
    expect((tester.getCenter(find.byType(Billo)) - const Offset(390 / 2, 844 / 2)).distance, lessThan(0.5));
    await settleBoot(tester, rounds: 12, step: const Duration(milliseconds: 200));
  });

  testWidgets('splash is midnight, shows the wordmark + tagline, light status bar', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byType(SplashView), findsOneWidget);
    expect(find.text('Phone lene se pehle, check karein.'), findsOneWidget);
    expect(find.byKey(const Key('splashWordmark')), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(
      find.descendant(of: find.byType(SplashView), matching: find.byType(Scaffold)),
    );
    expect(scaffold.backgroundColor, SplashView.background);
    final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find.descendant(of: find.byType(SplashView), matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>)),
    );
    expect(region.value.statusBarIconBrightness, Brightness.light);
    await settleBoot(tester, rounds: 12, step: const Duration(milliseconds: 200));
  });

  testWidgets('holds for the 1.5 s floor, then goes home exactly once', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}));
    await settleBoot(tester); // ~400 ms: bootstrap done, floor not reached
    expect(find.byType(SplashView), findsOneWidget);
    expect(find.byType(HomeView), findsNothing);
    await settleBoot(tester, rounds: 14, step: const Duration(milliseconds: 150));
    expect(find.byType(HomeView), findsOneWidget);
    expect(find.byType(SplashView), findsNothing);
  });

  testWidgets('tap skips the floor once bootstrap is done', (tester) async {
    await boot(tester, await testPrefs());
    await settleBoot(tester); // bootstrap finished, still inside the 1.5 s floor
    expect(find.byType(SplashView), findsOneWidget);
    await tester.tap(find.byType(SplashView));
    await settleBoot(tester, rounds: 6, step: const Duration(milliseconds: 100));
    expect(find.byType(WelcomeView), findsOneWidget, reason: 'tap-to-skip must leave before the floor');
    await settleBoot(tester, rounds: 8, step: const Duration(milliseconds: 200));
  });

  testWidgets('a tap before bootstrap finishes leaves as soon as it does, once', (tester) async {
    await boot(tester, await testPrefs());
    await tester.tap(find.byType(SplashView));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.byType(SplashView));
    await settleBoot(tester, rounds: 6, step: const Duration(milliseconds: 100));
    expect(find.byType(WelcomeView), findsOneWidget);
    await settleBoot(tester, rounds: 8, step: const Duration(milliseconds: 200));
    expect(find.byType(WelcomeView), findsOneWidget);
  });

  testWidgets('hand-off to home is a fade over the splash, never a push slide', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}));
    var sawHome = false;
    for (var i = 0; i < 60; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 50));
      final home = find.byType(HomeView, skipOffstage: false);
      if (home.evaluate().isEmpty) continue;
      sawHome = true;
      // Launch must not look like navigating "into" the app: no Cupertino
      // slide (with its edge shadow) carrying the shell in from the right.
      expect(
        find.ancestor(of: home, matching: find.byType(CupertinoPageTransition)),
        findsNothing,
        reason: 'home slid in like a pushed page',
      );
      // While home is still fading in, the splash stays underneath it.
      final fades = find.ancestor(of: home, matching: find.byType(FadeTransition));
      final midFade = fades.evaluate().any((e) => (e.widget as FadeTransition).opacity.value < 1);
      if (midFade) expect(find.byType(SplashView, skipOffstage: false), findsOneWidget);
    }
    expect(sawHome, isTrue);
  });

  for (final (name, size, scale) in [
    ('iPhone SE 1st gen', const Size(320, 568), 1.0),
    ('small phone, big text', const Size(360, 640), 1.6),
    ('landscape phone', const Size(844, 390), 1.0),
  ]) {
    testWidgets('no overflow on $name', (tester) async {
      SplashView.floor = const Duration(seconds: 30); // stay on the splash
      await boot(tester, await testPrefs({'onboarded': true}), size: size, textScale: scale);
      await settleBoot(tester, rounds: 12, step: const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byType(SplashView), findsOneWidget);
      expect(find.text('Phone lene se pehle, check karein.'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('reduce motion: no sonar, short floor, still navigates', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}), reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SonarRings), findsNothing);
    await settleBoot(tester, rounds: 8, step: const Duration(milliseconds: 100));
    expect(find.byType(HomeView), findsOneWidget);
  });

  test('native launch images exist at the sizes the config promises', () {
    int width(String path) {
      final b = File(path).readAsBytesSync();
      return (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19]; // PNG IHDR width
    }

    expect(width('assets/brand/splash_mark.png'), 768); // 192 dp at 4x
    expect(width('assets/brand/splash_mark_android12.png'), 1152); // 288 dp icon box at 4x
    final yaml = File('flutter_native_splash.yaml').readAsStringSync();
    expect(yaml, contains('color: "#111114"'));
    expect(SplashView.background, const Color(0xFF111114));
  });
}

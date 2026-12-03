import 'package:approved_hai/app/app_widget.dart';
import 'package:approved_hai/app/mvvm/view/home/home_view.dart';
import 'package:approved_hai/app/mvvm/view/splash/splash_view.dart';
import 'package:approved_hai/app/mvvm/view/welcome/welcome_view.dart';
import 'package:approved_hai/app/repository/localdb/app_database.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  setUp(() {
    HapticService.enabled = false;
    SoundService.enabled = false;
    SplashView.floor = const Duration(milliseconds: 200);
    // Cached asset futures from an earlier test never resume under a new fake clock.
    rootBundle.clear();
  });

  Future<void> boot(WidgetTester tester, PrefsService prefs) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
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
    expect(find.byType(SplashView), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('first launch: splash → onboarding → disclaimer gate → home', (tester) async {
    final prefs = await testPrefs();
    await boot(tester, prefs);
    expect(find.byType(WelcomeView), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('welcomeNext')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
    }
    expect(find.text('Ek zaroori baat'), findsOneWidget);
    // Start stays disabled until the disclaimer is acknowledged.
    await tester.tap(find.byKey(const Key('welcomeStart')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(WelcomeView), findsOneWidget);

    await tester.tap(find.byKey(const Key('welcomeAgree')));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const Key('welcomeStart')));
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 200));
    }
    expect(find.byType(HomeView), findsOneWidget);
    expect(prefs.onboarded, isTrue);
  });

  testWidgets('returning user goes straight home', (tester) async {
    await boot(tester, await testPrefs({'onboarded': true}));
    expect(find.byType(HomeView), findsOneWidget);
  });

  testWidgets('starts in the saved theme mode', (tester) async {
    await boot(tester, await testPrefs({'theme_mode': 'dark', 'onboarded': true}));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}

import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/custom_widgets/developer/developer_widgets.dart';
import 'package:approved_hai/app/mvvm/view/settings/notification_permission_sheet.dart';
import 'package:approved_hai/app/mvvm/view/settings/settings_view.dart';
import 'package:approved_hai/app/mvvm/view_model/settings/notification_settings_view_model.dart';
import 'package:approved_hai/app/repository/localdb/app_database.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/notification_planner.dart';
import 'package:approved_hai/app/services/notification_service.dart';
import 'package:approved_hai/app/services/prayer_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/pump_app.dart';

class _FakeNotifications extends NotificationService {
  final plans = <NotifPrefs>[];
  var tests = 0;
  var opened = 0;
  NotifPermission status = NotifPermission.granted;

  @override
  Future<int> reschedule(NotifPrefs prefs) async {
    plans.add(prefs);
    return 0;
  }

  @override
  Future<NotifPermission> permission() async => status;

  @override
  Future<NotifPermission> requestPermission() async => status;

  @override
  Future<void> openSystemSettings() async => opened++;

  @override
  Future<void> showTest(NotifPrefs prefs) async => tests++;
}

void main() {
  setUp(() {
    HapticService.enabled = false;
    SoundService.enabled = false;
    rootBundle.clear();
  });

  late _FakeNotifications service;
  late PrefsService prefs;

  Future<void> pump(WidgetTester tester, {Map<String, Object> values = const {}, bool settings = true}) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    service = _FakeNotifications();
    prefs = await testPrefs(values);
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) =>
                  TextButton(onPressed: () => showNotificationPrimer(context, ref), child: const Text('PRIMER')),
            ),
          ),
        ),
        GoRoute(path: '/settings', builder: (_, _) => const SettingsView()),
        GoRoute(
          path: '/developer',
          builder: (_, _) => const Scaffold(body: Text('DEV PAGE')),
        ),
        GoRoute(
          path: '/about',
          builder: (_, _) => const Scaffold(body: Text('ABOUT PAGE')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          appDatabaseProvider.overrideWithValue(db),
          deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
          notificationServiceProvider.overrideWithValue(service),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light(),
          builder: (context, c) =>
              MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: true), child: c!),
        ),
      ),
    );
    if (settings) router.push('/settings');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> show(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 150, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
  }

  Future<void> tapSwitch(WidgetTester tester, String key) async {
    final f = find.byKey(Key(key));
    await show(tester, f);
    await tester.tap(f);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('developer card sits near the top and opens the developer page', (tester) async {
    await pump(tester);
    expect(find.byType(DeveloperCreditCard), findsOneWidget);
    expect(find.text('Notifications'.toUpperCase()), findsOneWidget);
    await tester.tap(find.byType(DeveloperCreditCard));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('DEV PAGE'), findsOneWidget);
  });

  testWidgets('"About Approved Hai?" opens the about page', (tester) async {
    await pump(tester);
    final about = find.byKey(const Key('setAbout'));
    await show(tester, about);
    expect(find.text('About Approved Hai?'), findsOneWidget);
    await tester.tap(about);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('ABOUT PAGE'), findsOneWidget);
  });

  testWidgets('each switch saves and re-plans notifications', (tester) async {
    await pump(tester);

    await tapSwitch(tester, 'setNotifFun');
    expect(prefs.notifFun, isFalse);
    expect(service.plans.last.fun, isFalse);

    await tapSwitch(tester, 'setNotifLunch');
    expect(prefs.notifLunch, isFalse);
    expect(service.plans.last.lunch, isFalse);

    await tapSwitch(tester, 'setNotifNamaz');
    expect(prefs.notifNamaz, isTrue);
    expect(service.plans.last.namaz, isTrue);
    expect(find.textContaining('Aaj: Fajr'), findsOneWidget);
    expect(service.plans, hasLength(3));
  });

  testWidgets('madhab and city changes re-plan with the new values', (tester) async {
    await pump(tester, values: {'notif_namaz': true});

    final shafi = find.text('Shafi');
    await show(tester, shafi);
    await tester.tap(shafi);
    await tester.pump(const Duration(milliseconds: 300));
    expect(prefs.madhab, 'shafi');
    expect(service.plans.last.madhab, AsrMadhab.shafi);

    final city = find.byKey(const Key('setCity'));
    await show(tester, city);
    await tester.tap(city);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.enterText(find.byKey(const Key('citySearch')), 'quet');
    await tester.pump();
    expect(find.byKey(const Key('city_lahore')), findsNothing);
    await tester.tap(find.byKey(const Key('city_quetta')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(prefs.cityId, 'quetta');
    expect(service.plans.last.cityId, 'quetta');
    expect(find.text('Quetta, Balochistan'), findsOneWidget);
  });

  testWidgets('test notification is sent when allowed', (tester) async {
    await pump(tester);
    final row = find.byKey(const Key('setNotifTest'));
    await show(tester, row);
    await tester.tap(row);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(service.tests, 1);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('blocked permission: banner shows, switching on offers system Settings and stays off', (tester) async {
    await pump(tester, values: {'notif_fun': false});
    service.status = NotifPermission.blocked;
    // Lunch is still on, so the banner explains why nothing arrives.
    final container = ProviderScope.containerOf(tester.element(find.byType(SettingsView)));
    await tester.runAsync(() => container.read(notificationSettingsProvider.notifier).refreshPermission());
    await tester.pump();
    expect(find.byKey(const Key('notifBanner')), findsOneWidget);

    await tapSwitch(tester, 'setNotifFun');
    expect(find.text('Notifications band hain'), findsWidgets);
    await tester.tap(find.text('Settings kholein'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(service.opened, 1);
    expect(prefs.notifFun, isFalse);
    expect(service.plans, isEmpty);
  });

  group('Billo pre-permission sheet', () {
    Future<void> open(WidgetTester tester) async {
      await pump(tester, settings: false);
      await tester.tap(find.text('PRIMER'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Billo aap ko yaad dilaye?'), findsOneWidget);
    }

    testWidgets('"Haan, bhejo" asks, then turns tips, lunch and namaz on', (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('primerYes')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(prefs.notifAsked, isTrue);
      expect([prefs.notifFun, prefs.notifLunch, prefs.notifNamaz], [true, true, true]);
      expect(service.plans.last.namaz, isTrue);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('"Abhi nahi" turns everything off and never asks the system', (tester) async {
      await open(tester);
      service.status = NotifPermission.denied;
      await tester.tap(find.byKey(const Key('primerNo')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(prefs.notifAsked, isTrue);
      expect([prefs.notifFun, prefs.notifLunch, prefs.notifNamaz], [false, false, false]);
      expect(prefs.notifOsAsked, isFalse);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('a refused system dialog leaves notifications off', (tester) async {
      await open(tester);
      service.status = NotifPermission.blocked;
      await tester.tap(find.byKey(const Key('primerYes')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(find.text('Rehne dein'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(prefs.notifAsked, isTrue);
      expect(prefs.notifFun, isFalse);
      expect(service.opened, 0);
    });
  });
}

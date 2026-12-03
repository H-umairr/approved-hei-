import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opens an in-memory prefs store for tests.
Future<PrefsService> testPrefs([Map<String, Object> values = const {}]) async {
  SharedPreferences.setMockInitialValues(values);
  return PrefsService(await SharedPreferences.getInstance());
}

/// Pumps [child] inside the real theme, global keys and a ProviderScope with
/// test prefs and no accelerometer.
Future<void> pumpApp(
  WidgetTester tester,
  Widget child, {
  ThemeMode themeMode = ThemeMode.light,
  bool reduceMotion = false,
}) async {
  HapticService.enabled = false;
  final prefs = await testPrefs();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
      ],
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        scaffoldMessengerKey: rootMessengerKey,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: themeMode,
        builder: (context, c) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: c!,
        ),
        home: Scaffold(body: child),
      ),
    ),
  );
}

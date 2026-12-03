import 'package:approved_hai/app/app_widget.dart';
import 'package:approved_hai/app/custom_widgets/surfaces/app_card.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  Future<void> boot(WidgetTester tester, PrefsService prefs) async {
    HapticService.enabled = false;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
        ],
        child: const ApprovedHaiApp(),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('boots to the kit preview with the hero card', (tester) async {
    await boot(tester, await testPrefs());
    expect(find.text('Approved Hai?'), findsOneWidget);
    expect(find.byType(HeroCard), findsOneWidget);
  });

  testWidgets('starts in the saved theme mode', (tester) async {
    await boot(tester, await testPrefs({'theme_mode': 'dark'}));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}

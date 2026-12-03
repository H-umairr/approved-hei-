import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/mvvm/view/guide/guide_view.dart';
import 'package:approved_hai/app/mvvm/view/phones/phones_view.dart';
import 'package:approved_hai/app/mvvm/view/settings/settings_view.dart';
import 'package:approved_hai/app/mvvm/view/share/share_view.dart';
import 'package:approved_hai/app/mvvm/view/welcome/welcome_view.dart';
import 'package:approved_hai/app/mvvm/model/duty_result.dart';
import 'package:approved_hai/app/mvvm/model/result.dart';
import 'package:approved_hai/app/repository/apis/weboc_api.dart';
import 'package:approved_hai/app/repository/check_repository.dart';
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

class _OfflineWeboc implements WebocApi {
  @override
  Future<Result<DutyResult>> lookup(String imei) async => const Err(Failure(FailureKind.noInternet));
}

/// Every new screen renders at phone size, in light and dark, at text
/// scale 1.0 and 1.6, without overflow or exceptions.
void main() {
  setUp(() {
    HapticService.enabled = false;
    SoundService.enabled = false;
    rootBundle.clear();
  });

  Future<ProviderContainer> pump(
    WidgetTester tester,
    Widget Function(ProviderContainer c) screen, {
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
    Future<void> Function(ProviderContainer c)? seed,
  }) async {
    tester.view.physicalSize = const Size(1080, 2340); // 360×780 logical
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final db = AppDatabase(NativeDatabase.memory());
    final container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(await testPrefs({'shop_name': 'Ali Mobiles'})),
        appDatabaseProvider.overrideWithValue(db),
        webocApiProvider.overrideWithValue(_OfflineWeboc()),
        deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await db.close();
    });
    if (seed != null) await tester.runAsync(() => seed(container));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
            child: c!,
          ),
          home: screen(container),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 15)));
      await tester.pump(const Duration(milliseconds: 250));
    }
    return container;
  }

  var recordId = -1;
  Future<void> seedRecord(ProviderContainer c) async {
    final repo = c.read(checkRepositoryProvider);
    final batch = await repo.createBatch('Test');
    final r = await repo.addPending(batch.id, '356938035643809');
    await repo.setPta(r!.id, 'IMEI 356938035643809 is compliant (PTA Approved/Registered).');
    recordId = r.id;
  }

  for (final scale in [1.0, 1.6]) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final tag = '${mode.name} ×$scale';

      testWidgets('Phones renders the list ($tag)', (tester) async {
        await pump(tester, (_) => const PhonesView(), textScale: scale, mode: mode);
        expect(find.text('Phones'), findsOneWidget);
        expect(find.textContaining('Passport'), findsWidgets);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Settings renders ($tag)', (tester) async {
        await pump(tester, (_) => const SettingsView(), textScale: scale, mode: mode);
        expect(find.text('Settings'), findsOneWidget);
        // The shop name sits below the Notifications section: scroll to it.
        await tester.scrollUntilVisible(find.text('Ali Mobiles'), 300, scrollable: find.byType(Scrollable).first);
        expect(find.text('Ali Mobiles'), findsOneWidget);
        // Let the reveal animations of the scrolled-in rows (and any rows
        // they lay out in turn) finish.
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('Guide renders ($tag)', (tester) async {
        await pump(tester, (_) => const GuideView(), textScale: scale, mode: mode);
        expect(find.text('PTA guide'), findsWidgets);
        await tester.pump(const Duration(seconds: 1));
        expect(find.textContaining('0800-55055', skipOffstage: false), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Welcome renders ($tag)', (tester) async {
        await pump(tester, (_) => const WelcomeView(), textScale: scale, mode: mode);
        expect(find.text('IMEI check karein'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Share card masks the IMEI ($tag)', (tester) async {
        await pump(
          tester,
          (_) => ShareView(recordId: recordId),
          textScale: scale,
          mode: mode,
          seed: seedRecord,
        );
        expect(find.byType(ShareCard), findsOneWidget);
        expect(find.text('APPROVED'), findsOneWidget);
        expect(find.textContaining('356938035643809'), findsNothing);
        expect(find.text('3569 •••• •••• 809'), findsOneWidget);
        expect(find.text('Ali Mobiles'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

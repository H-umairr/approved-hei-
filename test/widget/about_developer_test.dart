import 'package:approved_hai/app/config/app_about.dart';
import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/config/app_urls.dart';
import 'package:approved_hai/app/custom_widgets/developer/developer_widgets.dart';
import 'package:approved_hai/app/mvvm/view/about/about_app_view.dart';
import 'package:approved_hai/app/mvvm/view/developer/developer_view.dart';
import 'package:approved_hai/app/mvvm/view/welcome/welcome_view.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/link_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  final opened = <Uri>[];

  setUp(() {
    HapticService.enabled = false;
    SoundService.enabled = false;
    opened.clear();
    LinkService.launcher = (uri) async {
      opened.add(uri);
      return true;
    };
  });

  Future<void> pump(
    WidgetTester tester,
    Widget screen, {
    Size size = const Size(390, 844),
    double textScale = 1,
    ThemeMode mode = ThemeMode.light,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(await testPrefs()),
          deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
        ],
        child: MaterialApp(
          navigatorKey: rootNavigatorKey,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: mode,
          builder: (context, c) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale), disableAnimations: reduceMotion),
            child: c!,
          ),
          home: screen,
        ),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  /// Scrolls [f] into the middle of the viewport (clear of pinned bars).
  Future<void> scrollTo(WidgetTester tester, Finder f) async {
    await tester.scrollUntilVisible(f, 300, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    await Scrollable.ensureVisible(tester.element(f), alignment: 0.5);
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('About', () {
    testWidgets('says why the app exists, every promise, and who made it', (tester) async {
      await pump(tester, const AboutAppView());
      expect(find.text(AppAbout.missionTitle), findsOneWidget);
      expect(find.text(AppAbout.mission), findsOneWidget);
      for (final f in AppAbout.facts) {
        expect(find.text(f), findsOneWidget);
      }
      for (final s in AppAbout.sources) {
        await scrollTo(tester, find.text(s.title));
      }
      for (final point in AppAbout.points) {
        await scrollTo(tester, find.text(point.body));
        expect(find.text(point.title), findsOneWidget);
      }
      await scrollTo(tester, find.byType(DeveloperCreditCard));
      expect(find.text(AppDeveloper.name), findsOneWidget);
      expect(find.text(AppDeveloper.credit.toUpperCase()), findsOneWidget);
    });

    testWidgets('official source rows open the official sites', (tester) async {
      await pump(tester, const AboutAppView());
      await scrollTo(tester, find.byKey(const Key('aboutWeboc')));
      await tester.tap(find.byKey(const Key('aboutDirbs')));
      await tester.tap(find.byKey(const Key('aboutWeboc')));
      await tester.pump();
      expect(opened, [Uri.parse(AppUrls.dirbs), Uri.parse(AppUrls.weboc)]);
    });

    testWidgets('the credit card opens the developer page', (tester) async {
      await pump(tester, const AboutAppView());
      await scrollTo(tester, find.byType(DeveloperCreditCard));
      await tester.tap(find.byType(DeveloperCreditCard));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(DeveloperView), findsOneWidget);
    });

    test('the disclaimer keeps its key promises', () {
      final all = AppAbout.points.map((p) => '${p.title} ${p.body}').join(' ');
      for (final must in ['PTA', 'FBR', 'Customs', 'DIRBS', 'WeBOC', 'andaza', 'server', 'ads', 'tracking']) {
        expect(all, contains(must));
      }
    });
  });

  group('Developer', () {
    testWidgets('shows the real name, credit and every contact', (tester) async {
      await pump(tester, const DeveloperView());
      expect(find.text(AppDeveloper.name), findsWidgets);
      expect(find.text(AppDeveloper.credit.toUpperCase()), findsOneWidget);
      for (final link in DevLink.values) {
        await scrollTo(tester, find.byKey(Key('dev_${link.name}')));
        expect(find.text(link.handle), findsOneWidget);
      }
    });

    testWidgets('contact rows open WhatsApp, email, LinkedIn and Instagram', (tester) async {
      await pump(tester, const DeveloperView());
      for (final link in DevLink.values) {
        await scrollTo(tester, find.byKey(Key('dev_${link.name}')));
        await tester.tap(find.byKey(Key('dev_${link.name}')));
        await tester.pump();
      }
      expect(opened.map((u) => '${u.scheme}:${u.host}${u.path}'), [
        'https:wa.me/923184431218',
        'mailto:iam.umairimran@gmail.com',
        'https:www.linkedin.com/in/umair-hashmi/',
        'https:www.instagram.com/iam_umairhashmi/',
      ]);
    });

    testWidgets('the CTA starts a WhatsApp chat or an email', (tester) async {
      await pump(tester, const DeveloperView());
      await scrollTo(tester, find.byKey(const Key('devCtaEmail')));
      await tester.tap(find.byKey(const Key('devCtaWhatsapp')));
      await tester.tap(find.byKey(const Key('devCtaEmail')));
      await tester.pump();
      expect(opened.map((u) => u.scheme), ['https', 'mailto']);
      expect(opened.first.host, 'wa.me');
      expect(find.text("Let's build it."), findsOneWidget);
    });

    testWidgets('long-press copies the contact', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
        return null;
      });
      addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await pump(tester, const DeveloperView());
      await scrollTo(tester, find.byKey(const Key('dev_email')));
      await tester.longPress(find.byKey(const Key('dev_email')));
      await tester.pump(const Duration(milliseconds: 300));
      expect(copied, AppDeveloper.email);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('render matrix', () {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      for (final (size, scale) in [(const Size(320, 568), 1.6), (const Size(390, 844), 1.0)]) {
        final tag = '${mode.name}, ${size.width.toInt()}w, ${scale}x';
        testWidgets('About renders ($tag)', (tester) async {
          await pump(tester, const AboutAppView(), size: size, textScale: scale, mode: mode);
          expect(tester.takeException(), isNull);
          await scrollTo(tester, find.byType(DeveloperCreditCard));
          expect(tester.takeException(), isNull);
        });
        testWidgets('Developer renders ($tag)', (tester) async {
          await pump(tester, const DeveloperView(), size: size, textScale: scale, mode: mode);
          expect(tester.takeException(), isNull);
          await scrollTo(tester, find.byKey(const Key('devCtaEmail')));
          expect(tester.takeException(), isNull);
        });
        testWidgets('Welcome renders ($tag)', (tester) async {
          await pump(tester, const WelcomeView(), size: size, textScale: scale, mode: mode);
          for (var i = 0; i < 3; i++) {
            await tester.tap(find.byKey(const Key('welcomeNext')));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 600));
            expect(tester.takeException(), isNull);
          }
          expect(find.text('Ek zaroori baat'), findsOneWidget);
        });
      }
    }

    testWidgets('reduce motion: developer page is fully drawn and still', (tester) async {
      await pump(tester, const DeveloperView(), reduceMotion: true);
      expect(tester.takeException(), isNull);
      expect(find.byType(DeveloperAvatar), findsWidgets);
    });
  });

  testWidgets('Welcome: Start stays locked until the disclaimer is ticked', (tester) async {
    await pump(tester, const WelcomeView());
    await tester.tap(find.text('Skip'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    final start = find.byKey(const Key('welcomeStart'));
    expect(start, findsOneWidget);
    expect(tester.widget<Opacity>(find.descendant(of: start, matching: find.byType(Opacity)).first).opacity, 0.45);
    await tester.tap(find.byKey(const Key('welcomeAgree')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Opacity>(find.descendant(of: start, matching: find.byType(Opacity)).first).opacity, 1);
  });
}

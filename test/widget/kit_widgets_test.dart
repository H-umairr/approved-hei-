import 'package:approved_hai/app/custom_widgets/feedback/app_hud.dart';
import 'package:approved_hai/app/custom_widgets/icons3d/icon_3d.dart';
import 'package:approved_hai/app/custom_widgets/snackbars/app_snackbar.dart';
import 'package:approved_hai/app/custom_widgets/surfaces/app_card.dart';
import 'package:approved_hai/app/custom_widgets/surfaces/float_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  setUp(AppSnackbar.reset);

  group('AppSnackbar', () {
    testWidgets('shows the message and drops a duplicate within 3 s', (tester) async {
      await pumpApp(tester, const SizedBox());
      expect('Saved'.showSuccess(), isTrue);
      await tester.pump();
      expect(find.text('Saved'), findsOneWidget);
      expect('Saved'.showSuccess(), isFalse);
    });

    testWidgets('allows the same message again after 3 s', (tester) async {
      var now = DateTime(2026, 12, 3, 10);
      AppSnackbar.clock = () => now;
      await pumpApp(tester, const SizedBox());
      expect('Saved'.showInfo(), isTrue);
      now = now.add(const Duration(seconds: 4));
      expect('Saved'.showInfo(), isTrue);
    });

    testWidgets('action runs and closes the toast', (tester) async {
      var undone = false;
      await pumpApp(tester, const SizedBox());
      'Deleted'.showSuccess(actionLabel: 'Undo', onAction: () => undone = true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(undone, isTrue);
      expect(find.text('Deleted'), findsNothing);
    });
  });

  group('AppHud', () {
    testWidgets('a quick task never shows the card', (tester) async {
      await pumpApp(tester, const SizedBox());
      final ctx = tester.element(find.byType(SizedBox).first);
      late int answer;
      AppHud.run(ctx, () async => 7, label: 'Working…').then((v) => answer = v);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 10));
      expect(answer, 7);
      expect(find.text('Working…'), findsNothing);
    });

    testWidgets('a slow task shows the card, then removes it', (tester) async {
      await pumpApp(tester, const SizedBox());
      final ctx = tester.element(find.byType(SizedBox).first);
      var done = false;
      AppHud.run(
        ctx,
        () => Future<void>.delayed(const Duration(milliseconds: 600)),
        label: 'Working…',
      ).then((_) => done = true);
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Working…'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(done, isTrue);
      expect(find.text('Working…'), findsNothing);
    });

    testWidgets('errors pass through and the card still goes', (tester) async {
      await pumpApp(tester, const SizedBox());
      final ctx = tester.element(find.byType(SizedBox).first);
      Object? error;
      AppHud.run<void>(ctx, () async => throw StateError('boom'), label: 'Working…').catchError((Object e) {
        error = e;
      });
      await tester.pumpAndSettle();
      expect(error, isA<StateError>());
      expect(find.text('Working…'), findsNothing);
    });
  });

  group('Icon3D', () {
    testWidgets('every kind renders an SVG at its size', (tester) async {
      await pumpApp(tester, Wrap(children: [for (final k in Icon3DKind.values) Icon3D(k, size: 48)]));
      expect(find.byType(SvgPicture), findsNWidgets(Icon3DKind.values.length));
      expect(tester.getSize(find.byType(Icon3D).first), const Size(48, 48));
    });

    testWidgets('float adds Float3D only when asked', (tester) async {
      await pumpApp(tester, const Column(children: [Icon3D(Icon3DKind.coins), Icon3D(Icon3DKind.news, float: true)]));
      expect(find.byType(Float3D), findsOneWidget);
    });
  });

  group('Float3D', () {
    testWidgets('bobs over time', (tester) async {
      await pumpApp(
        tester,
        const Center(child: Float3D(size: 100, phase: 0.25, child: SizedBox.square(dimension: 100))),
      );
      Offset pos() => tester.getTopLeft(find.byType(SizedBox).last);
      final a = pos();
      await tester.pump(const Duration(milliseconds: 1400));
      expect(pos(), isNot(a));
    });

    testWidgets('stays still under reduced motion', (tester) async {
      await pumpApp(
        tester,
        const Center(child: Float3D(size: 100, phase: 0.25, gyro: true, child: SizedBox.square(dimension: 100))),
        reduceMotion: true,
      );
      expect(find.descendant(of: find.byType(Float3D), matching: find.byType(Transform)), findsNothing);
    });
  });

  group('Cards', () {
    testWidgets('AppCard is tappable only with onTap', (tester) async {
      var taps = 0;
      await pumpApp(
        tester,
        Column(
          children: [
            const AppCard(child: Text('Plain')),
            AppCard(onTap: () => taps++, child: const Text('Tap me')),
          ],
        ),
      );
      await tester.tap(find.text('Tap me'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    testWidgets('HeroCard paints the midnight gradient and white text', (tester) async {
      await pumpApp(tester, const HeroCard(child: Text('Check karein')));
      final text = tester.widget<RichText>(
        find.descendant(of: find.text('Check karein'), matching: find.byType(RichText)),
      );
      expect(text.text.style?.color, Colors.white);
      final box = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .firstWhere((d) => d.decoration is BoxDecoration && (d.decoration as BoxDecoration).gradient != null);
      expect(box, isNotNull);
    });

    testWidgets('HeroCard tilt wraps it in a gyro Float3D', (tester) async {
      await pumpApp(tester, const HeroCard(tilt: true, child: Text('x')));
      final f = tester.widget<Float3D>(find.byType(Float3D));
      expect(f.gyro, isTrue);
      expect(f.float, isFalse);
    });
  });
}

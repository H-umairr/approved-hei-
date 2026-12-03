import 'package:approved_hai/app/config/app_colors.dart';
import 'package:approved_hai/app/custom_widgets/navigation/page_scaffold.dart';
import 'package:approved_hai/app/custom_widgets/surfaces/canvas_pattern.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

void main() {
  Widget page({Widget? bottom, List<Widget> actions = const []}) => AppSliverPage(
    title: 'History',
    subtitle: '12 checks',
    showBack: false,
    actions: actions,
    bottom: bottom,
    slivers: [SliverList.builder(itemCount: 60, itemBuilder: (_, i) => SizedBox(height: 64, child: Text('Row $i')))],
  );

  testWidgets('large title collapses into a pinned compact bar; actions never scroll away', (tester) async {
    await pumpApp(tester, page(actions: [const Icon(Icons.settings, key: Key('action'))]));
    await tester.pumpAndSettle();

    // At rest: only the large title, no compact title yet.
    expect(find.text('History'), findsOneWidget);
    expect(find.text('12 checks'), findsOneWidget);
    final actionTop = tester.getTopLeft(find.byKey(const Key('action'))).dy;

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -900));
    await tester.pumpAndSettle();

    // The action sits exactly where it was: the bar is pinned.
    expect(tester.getTopLeft(find.byKey(const Key('action'))).dy, actionTop);
    // The compact title has faded in (large one scrolled under the bar).
    expect(find.text('History'), findsWidgets);
    expect(find.text('Row 0'), findsNothing);
  });

  testWidgets('bottom strip pins under the bar', (tester) async {
    await pumpApp(
      tester,
      page(
        bottom: const SizedBox(height: 40, child: Text('Search', key: Key('strip'))),
      ),
    );
    await tester.pumpAndSettle();

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1200));
    await tester.pumpAndSettle();

    final strip = tester.getTopLeft(find.byKey(const Key('strip'))).dy;
    expect(strip, greaterThanOrEqualTo(kPageBarHeight - 1));
    expect(strip, lessThan(kPageBarHeight + 60));
  });

  testWidgets('PageScaffold keeps its title fixed above a scrolling body', (tester) async {
    await pumpApp(
      tester,
      PageScaffold(
        title: 'Settings',
        body: ListView(children: [for (var i = 0; i < 60; i++) SizedBox(height: 64, child: Text('Item $i'))]),
      ),
    );
    await tester.pumpAndSettle();
    final top = tester.getTopLeft(find.text('Settings')).dy;
    await tester.drag(find.byType(ListView), const Offset(0, -900));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('Settings')).dy, top);
  });

  testWidgets('dark mode renders without errors', (tester) async {
    await pumpApp(tester, page(), themeMode: ThemeMode.dark);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('canvas background paints the doodle pattern and glows behind pages ($mode)', (tester) async {
      await pumpApp(tester, page(), themeMode: mode);
      await tester.pumpAndSettle();
      expect(find.byType(CanvasBackground), findsOneWidget);
      final pattern =
          tester.widget<CustomPaint>(find.byKey(const Key('canvasPattern'))).painter! as DoodlePatternPainter;
      final glows = tester.widget<CustomPaint>(find.byKey(const Key('canvasGlows'))).painter! as GlowPainter;
      // Visible texture, but quiet enough that text contrast is unaffected.
      expect(pattern.ink.a, inInclusiveRange(0.04, 0.10));
      expect(pattern.accent.a, lessThanOrEqualTo(0.30));
      expect(glows.lime.a, inInclusiveRange(0.08, 0.14));
      expect(glows.lime.withValues(alpha: 1), AppColors.lime);
      // The content still renders on top.
      expect(find.text('Row 0'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('canvas glows stay still under reduced motion', (tester) async {
    await pumpApp(tester, const CanvasBackground(child: SizedBox.expand()), reduceMotion: true);
    await tester.pump();
    final glows = tester.widget<CustomPaint>(find.byKey(const Key('canvasGlows'))).painter! as GlowPainter;
    expect(glows.lean, Offset.zero);
  });
}

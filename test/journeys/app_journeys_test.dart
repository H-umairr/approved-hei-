import 'dart:math' as math;

import 'package:approved_hai/app/config/app_colors.dart';
import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/custom_widgets/buttons/pressable.dart';
import 'package:approved_hai/app/custom_widgets/navigation/page_scaffold.dart';
import 'package:approved_hai/app/mvvm/view/calculator/calculator_view.dart';
import 'package:approved_hai/app/mvvm/view/home/home_view.dart';
import 'package:approved_hai/app/mvvm/view/news/news_view.dart';
import 'package:approved_hai/app/mvvm/view/result/result_view.dart';

import 'harness.dart';

const _dawnRss = '''<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0"><channel><title>Dawn Tech</title>
<item><title>Dawn exclusive: PTA blocks 2 lakh cloned phones</title>
<link>https://www.dawn.com/news/1</link><pubDate>Wed, 02 Dec 2026 09:00:00 +0500</pubDate></item>
</channel></rss>''';

/// Spec §9.3 journeys 26–30: news, sources, large text, silent mode, night.
void main() {
  testWidgets('J26 news reader: PTA headlines, tap opens the in-app browser', (t) async {
    final j = Journey();
    await j.boot(t);
    await j.go(t, AppRoutes.news, frames: 20);
    expect(find.byType(NewsView), findsOneWidget);
    final cards = find.descendant(of: find.byType(NewsView), matching: find.byType(Pressable));
    expect(cards, findsWidgets);
    await t.tap(find.textContaining('PTA Tax on iPhone 17').first);
    await j.settle(t, 4);
    expect(j.articles, hasLength(1));
    expect(j.articles.single.scheme, 'https');
  });

  testWidgets('J27 source picker: turning Dawn off in Settings drops Dawn items', (t) async {
    final j = Journey()..rss['dawn'] = _dawnRss;
    await j.boot(t);
    await j.go(t, AppRoutes.news, frames: 20);
    expect(find.textContaining('Dawn exclusive', skipOffstage: false), findsOneWidget);

    await j.push(t, AppRoutes.settings);
    await j.reveal(t, find.text('Dawn'));
    final row = find.ancestor(of: find.text('Dawn'), matching: find.byType(InfoRow));
    final toggle = find.descendant(of: row, matching: find.byType(Switch));
    await t.ensureVisible(toggle);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(toggle);
    await j.settle(t, 4);
    expect(j.prefs.disabledFeeds, contains('dawn'));
    j.router.pop();
    await j.settle(t, 12);

    expect(find.textContaining('Dawn exclusive', skipOffstage: false), findsNothing);
    expect(j.prefs.disabledFeeds, contains('dawn'));
  });

  testWidgets('J28 elderly user: text scale 1.6 — home, result and calculator without overflow', (t) async {
    final j = Journey()..dirbs.say(kCompliant);
    await j.boot(t, textScale: 1.6);
    expect(find.byType(HomeView), findsOneWidget);
    expect(t.takeException(), isNull);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.byType(ResultView), findsOneWidget);
    expect(t.takeException(), isNull);
    await j.push(t, AppRoutes.calculatorFor(usd: 878));
    expect(find.byType(CalculatorView), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('J29 silent-mode user: sound off → no sounds; haptics still fire', (t) async {
    final j = Journey()..dirbs.say(kCompliant);
    await j.boot(t, sound: false);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(j.sounds, isEmpty);
    expect(j.haptics, isNotEmpty);
  });

  testWidgets('J30 night user: system dark → dark theme on every tab, text contrast AA', (t) async {
    final j = Journey()..dirbs.say(kCompliant);
    await j.boot(t, brightness: Brightness.dark);
    BuildContext ctx() => t.element(find.byType(Scaffold).last);
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    for (final tab in [AppRoutes.phones, AppRoutes.news, AppRoutes.history, AppRoutes.home]) {
      await j.go(t, tab, frames: 6);
      expect(Theme.of(ctx()).brightness, Brightness.dark, reason: tab);
    }
    await j.checkFromHome(t, kN900);
    expect(Theme.of(ctx()).brightness, Brightness.dark);

    final p = AppPalette.dark;
    expect(_contrast(p.text, p.canvas), greaterThanOrEqualTo(4.5));
    expect(_contrast(p.textSecondary, p.canvas), greaterThanOrEqualTo(4.5));
    expect(_contrast(p.text, p.surface), greaterThanOrEqualTo(4.5));
    expect(_contrast(p.onPrimary, p.primary), greaterThanOrEqualTo(4.5));
  });
}

double _luminance(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _luminance(a), lb = _luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

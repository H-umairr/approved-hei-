import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/mvvm/model/check_record.dart';
import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:approved_hai/app/mvvm/view/calculator/calculator_view.dart';
import 'package:approved_hai/app/mvvm/view/guide/guide_view.dart';
import 'package:approved_hai/app/mvvm/view/home/home_view.dart';
import 'package:approved_hai/app/mvvm/view/result/result_view.dart';
import 'package:approved_hai/app/mvvm/view/share/share_view.dart';
import 'package:approved_hai/app/repository/apis/weboc_parser.dart';

import 'harness.dart';

/// Spec §9.3 journeys that start from one typed or pasted IMEI.
void main() {
  Future<List<CheckRecord>> history(Journey j, WidgetTester t) => j.run(t, () => j.repo.watchHistory().first);

  testWidgets('J1 first-time buyer: onboarding → valid IMEI → tax → PTA approved → history', (t) async {
    final j = Journey()..dirbs.say(kCompliant);
    await j.boot(t, onboarded: false);
    for (var i = 0; i < 3; i++) {
      await t.tap(find.byKey(const Key('welcomeNext')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }
    await j.tapKey(t, 'welcomeAgree', frames: 3);
    await j.tapKey(t, 'welcomeStart');
    expect(find.byType(HomeView), findsOneWidget);

    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('Rs 5,784'), findsWidgets);

    await j.checkPta(t);
    expect(find.text('APPROVED'), findsOneWidget);

    final saved = await history(j, t);
    expect(saved, hasLength(1));
    expect(saved.single.ptaStatus, PtaStatus.approved);
    expect(saved.single.totalPkr, 5784);
  });

  testWidgets('J2 OLX buyer: cloned IMEI → red stamp and complaint guidance', (t) async {
    final j = Journey()..dirbs.say(kCloned);
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('CLONED'), findsOneWidget);
    expect(find.text('Yeh phone mat khareedein'), findsOneWidget);
    await j.tapText(t, 'PTA complaint');
    expect(j.links.last, contains('complaint.pta.gov.pk'));
  });

  testWidgets('J4 shopkeeper shares a card with the shop name and a masked IMEI', (t) async {
    final j = Journey()..dirbs.say(kCompliant);
    await j.boot(t, prefsValues: {'shop_name': 'Hafeez Mobiles'});
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    await j.tapKey(t, 'shareButton');
    expect(find.byType(ShareCard), findsOneWidget);
    expect(find.text('Hafeez Mobiles'), findsOneWidget);
    expect(find.textContaining(kN900), findsNothing);
    expect(find.text(Imei.mask(kN900)), findsOneWidget);
    await j.tapKey(t, 'shareWhatsapp');
    expect(j.share.shared.single, isNot(contains(kN900)));
    expect(j.share.shared.single, contains(Imei.mask(kN900)));
  });

  testWidgets('J8 owner whose SIM stopped: non-compliant → BLOCK HOGA → register guide', (t) async {
    final j = Journey()..dirbs.say(kNonCompliant);
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('BLOCK HOGA'), findsOneWidget);
    await j.tapText(t, 'Register kaise karein');
    expect(find.byType(GuideView), findsOneWidget);
  });

  testWidgets('J9 typo: Luhn failure shows a hint and never reaches the network', (t) async {
    final j = Journey();
    await j.boot(t);
    final bad = '${kN900.substring(0, 14)}${(int.parse(kN900[14]) + 1) % 10}';
    await t.enterText(find.byKey(const Key('imeiField')), bad);
    await j.settle(t, 2);
    expect(find.text('Number galat lag raha hai'), findsWidgets);
    await j.tapKey(t, 'checkButton');
    expect(find.byType(ResultView), findsNothing);
    expect(j.weboc.posts, isEmpty);
    expect(await history(j, t), isEmpty);
  });

  testWidgets('J10 pasting "IMEI1: 35-693803-564380-9" cleans it to a valid IMEI', (t) async {
    final j = Journey()..clipboard = 'IMEI1: 35-693803-564380-9';
    await j.boot(t);
    await t.tap(find.byTooltip('Paste'));
    await j.settle(t, 3);
    final field = t.widget<TextField>(find.byKey(const Key('imeiField')));
    expect(Imei.clean(field.controller!.text), kN900);
    expect(find.text('Valid IMEI'), findsOneWidget);
  });

  testWidgets('J15 no internet: error snackbar, then the cached result with a "Purana result" badge', (t) async {
    final j = Journey();
    await j.boot(t);
    final other = imeiFrom('35693803564381');

    // Never checked + offline → noInternet, nothing saved.
    j.weboc.modes[other] = Weboc.offline;
    await j.checkFromHome(t, other);
    expect(find.text(const Failure(FailureKind.noInternet).message), findsOneWidget);
    expect(find.byType(ResultView), findsNothing);

    // Checked yesterday (cache is 26 h old), offline today → old result with a badge.
    await j.settle(t, 30); // snackbar goes
    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    await j.go(t, AppRoutes.home);
    await j.run(
      t,
      () => j.db.customStatement('UPDATE duty_cache SET fetched_at = ? WHERE imei = ?', [
        DateTime.now().subtract(const Duration(hours: 26)).millisecondsSinceEpoch ~/ 1000,
        kN900,
      ]),
    );
    j.weboc.modes[kN900] = Weboc.offline;
    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.byKey(const Key('staleBadge')), findsOneWidget);
    expect(find.textContaining('Purana result'), findsOneWidget);
  });

  testWidgets('J16 slow WeBOC: timeout message, retry succeeds', (t) async {
    final j = Journey();
    await j.boot(t);
    j.weboc.modes[kN900] = Weboc.timeout;
    await j.checkFromHome(t, kN900);
    expect(find.text(const Failure(FailureKind.timeout).message), findsOneWidget);
    j.weboc.modes[kN900] = Weboc.found;
    await j.settle(t, 30); // snackbar goes
    await j.tapKey(t, 'checkButton', frames: 16);
    expect(find.byType(ResultView), findsOneWidget);
    expect(find.text('Rs 5,784'), findsWidgets);
  });

  testWidgets('J17 WeBOC page changed: siteChanged message, logged', (t) async {
    final j = Journey();
    await j.boot(t);
    await j.initLog(t);
    j.weboc.modes[kN900] = Weboc.siteChanged;
    await j.checkFromHome(t, kN900);
    expect(find.text(const Failure(FailureKind.siteChanged).message), findsOneWidget);
    final log = await j.readLog(t);
    expect(log, contains('WeBOC siteChanged'));
    expect(log, isNot(contains(kN900)));
    expect(WebocParser.totalId, isNotEmpty);
  });

  testWidgets('J18 WeBOC Error.aspx: retried once automatically, then success', (t) async {
    final j = Journey();
    await j.boot(t);
    j.weboc.modes[kN900] = Weboc.errorAspxOnce;
    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    expect(j.weboc.posts, [kN900, kN900]);
  });

  testWidgets('J19 IMEI unknown to WeBOC: "record nahi mila" and the calculator is offered', (t) async {
    final j = Journey();
    await j.boot(t);
    j.weboc.modes[kN900] = Weboc.notFound;
    await j.checkFromHome(t, kN900);
    expect(find.text('WeBOC par record nahi mila'), findsOneWidget);
    await j.tapKey(t, 'openCalculator');
    expect(find.byType(CalculatorView), findsOneWidget);
  });

  testWidgets('J20 captcha quitter: sheet closed → captchaCancelled → SMS 8484 works', (t) async {
    final j = Journey()..dirbs.fail(FailureKind.captchaCancelled);
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text(const Failure(FailureKind.captchaCancelled).message), findsWidgets);
    await j.tapKey(t, 'sms8484');
    expect(j.links.last, 'sms:8484?body=$kN900');
  });

  testWidgets('J21 DIRBS down: WebView failure → PTA DVS app link', (t) async {
    final j = Journey()..dirbs.fail(FailureKind.webViewFailed);
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text(const Failure(FailureKind.webViewFailed).message), findsWidgets);
    await j.tapKey(t, 'dvsApp');
    expect(j.links.last, anyOf(contains('dvs_public_pta'), contains('id6737221141')));
  });

  testWidgets('J22 unknown PTA wording: grey card keeps the full message', (t) async {
    final j = Journey()..dirbs.say(kUnmapped);
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('Pata nahi chala'), findsWidgets);
    expect(find.text(kUnmapped), findsOneWidget);
    final saved = await history(j, t);
    expect(saved.single.ptaStatus, PtaStatus.unknown);
  });

  testWidgets('J23 repeat checker: the same IMEI within 24 h comes from cache', (t) async {
    final j = Journey();
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    expect(j.weboc.posts, hasLength(1));
    await j.go(t, AppRoutes.home);
    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    expect(j.weboc.posts, hasLength(1));
    expect(await history(j, t), hasLength(2));
  });

  testWidgets('J24 note taker: note saved and found through history search', (t) async {
    final j = Journey();
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    final note = find.textContaining('Note likhein');
    await t.scrollUntilVisible(note, 200, scrollable: find.byType(Scrollable).first);
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(note);
    await j.settle(t, 4);
    await t.enterText(find.byKey(const Key('noteField')), 'Ali bhai ka phone, 25k');
    await j.tapText(t, 'Save');
    expect(find.text('Ali bhai ka phone, 25k'), findsOneWidget);

    await j.go(t, AppRoutes.history);
    await t.enterText(find.byKey(const Key('historySearch')), 'ali bhai');
    await j.settle(t, 4);
    expect(find.textContaining('Ali bhai'), findsWidgets);
    await t.enterText(find.byKey(const Key('historySearch')), 'zzz');
    await j.settle(t, 4);
    expect(find.text('Kuch nahi mila'), findsOneWidget);
  });

  testWidgets('J25 history cleaner: swipe-delete, Undo restores', (t) async {
    final j = Journey();
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.go(t, AppRoutes.history);
    final tile = find.byType(Dismissible).first;
    await t.drag(tile, const Offset(-600, 0));
    await j.settle(t, 6);
    expect(await history(j, t), isEmpty);
    await j.tapText(t, 'Undo');
    expect(await history(j, t), hasLength(1));
  });
}

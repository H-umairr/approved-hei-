import 'package:approved_hai/app/mvvm/model/check_record.dart';
import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:approved_hai/app/mvvm/view/result/result_view.dart';
import 'package:approved_hai/app/repository/apis/dirbs_bridge.dart';

import '../journeys/harness.dart';

/// The DIRBS sheet hands back [DirbsAnswer.encode] (message + result icon);
/// the result view model saves it and the result screen shows it.
void main() {
  Future<List<CheckRecord>> history(Journey j, WidgetTester t) => j.run(t, () => j.repo.watchHistory().first);

  testWidgets('sheet answer with ok icon → APPROVED stamp, message verbatim, saved', (t) async {
    const answer = DirbsAnswer('IMEI is compliant (PTA Approved). Buy/sell at your own risk.', icon: 'ok_512.png');
    final j = Journey()..dirbs.say(answer.encode());
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    expect(find.byType(ResultView), findsOneWidget);
    await j.checkPta(t);

    expect(j.dirbs.asked, [kN900]);
    expect(find.text('APPROVED'), findsOneWidget);
    expect(find.text(answer.message), findsOneWidget);
    expect(find.text('Pata nahi chala'), findsNothing);
    final saved = await history(j, t);
    expect(saved.single.ptaStatus, PtaStatus.approved);
    expect(saved.single.ptaMessage, answer.message);
    expect(saved.single.ptaCheckedAt, isNotNull);
  });

  testWidgets('live cloned answer → CLONED stamp and warning card', (t) async {
    const answer = DirbsAnswer(
      'The device IMEI (356938035643809) is identified as duplicated/cloned. You may like to lodge a complaint '
      'via PTA CMS (https://complaint.pta.gov.pk/userlogin.aspx) for SIM pairing subject to '
      'verification/manufacturer confirmation.',
      icon: 'warning_512.png',
    );
    final j = Journey()..dirbs.say(answer.encode());
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('CLONED'), findsOneWidget);
    expect(find.text('Yeh phone mat khareedein'), findsOneWidget);
    expect((await history(j, t)).single.ptaStatus, PtaStatus.cloned);
  });

  testWidgets('new wording + blocked icon → BLOCKED, not "Pata nahi chala"', (t) async {
    const answer = DirbsAnswer('Is device ki service band hai.', icon: 'blocked_512.png');
    final j = Journey()..dirbs.say(answer.encode());
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('BLOCKED'), findsOneWidget);
    expect(find.text(answer.message), findsOneWidget);
    expect((await history(j, t)).single.ptaStatus, PtaStatus.blocked);
  });

  testWidgets('truly unmapped wording → PTA message is the headline, once', (t) async {
    const answer = DirbsAnswer('Shukriya. Aap ki darkhwast mausool ho gayi hai.');
    final j = Journey()..dirbs.say(answer.encode());
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect(find.text('PTA ne yeh jawab diya'), findsOneWidget);
    expect(find.text(answer.message), findsOneWidget);
    expect((await history(j, t)).single.ptaStatus, PtaStatus.unknown);
  });

  testWidgets('empty answer is treated as an unfinished check, never saved', (t) async {
    final j = Journey()..dirbs.say('   ');
    await j.boot(t);
    await j.checkFromHome(t, kN900);
    await j.checkPta(t);
    expect((await history(j, t)).single.ptaStatus, isNull);
    expect(find.byKey(const Key('sms8484')), findsOneWidget);
  });
}

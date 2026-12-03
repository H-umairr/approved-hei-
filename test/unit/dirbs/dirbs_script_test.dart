import 'dart:convert';
import 'dart:io';

import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:approved_hai/app/repository/apis/dirbs_bridge.dart';
import 'package:approved_hai/app/repository/apis/dirbs_script.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;

/// Fixtures: `dirbs_form.html` is the live page before submit (saved
/// 2026-12-03), `dirbs_result.html` the live answer page for a cloned IMEI.
void main() {
  late String formPage;
  late String resultPage;

  String box(String page) => html_parser.parse(page).querySelector('div.seo-score-content')!.outerHtml;

  /// What `window.__ahSnap()` returns on [page], built the same way in Dart.
  Map<String, Object?> snap(String page, {String notice = '', String title = 'DVS'}) {
    final doc = html_parser.parse(page);
    return {
      'ah': 1,
      'url': 'https://dirbs.pta.gov.pk/',
      'form': doc.getElementById('imei') != null,
      'html': doc.querySelector('div.seo-score-content')?.outerHtml ?? '',
      'notice': notice,
      'title': title,
      'ready': 'complete',
    };
  }

  /// The real answer page with another icon and message (same markup).
  String answerPage(String icon, String message) => resultPage
      .replaceFirst('warning_512.png', icon)
      .replaceFirstMapped(RegExp(r"(<p class='text'[^>]*>)[\s\S]*?(</p>)"), (m) => '${m[1]}\n    $message\n  ${m[2]}');

  setUpAll(() {
    formPage = File('test/fixtures/dirbs_form.html').readAsStringSync();
    resultPage = File('test/fixtures/dirbs_result.html').readAsStringSync();
  });

  group('live page structure (regression: the form was read as the answer)', () {
    test('the form sits inside div.seo-score-content before submit', () {
      final doc = html_parser.parse(formPage);
      final b = doc.querySelector('div.seo-score-content')!;
      expect(b.querySelector('#imei'), isNotNull);
      expect(b.querySelector('form#imei-form')!.attributes['method'], 'post');
      expect(b.querySelector('p.text'), isNull);
      // What the old reader returned: the box text, i.e. the button label.
      expect(b.text.replaceAll(RegExp(r'\s+'), ' ').trim(), 'Check');
    });

    test('form page → no answer, whole page or just the box', () {
      expect(DirbsReader.fromHtml(formPage), isNull);
      expect(DirbsReader.fromHtml(box(formPage)), isNull);
      expect(DirbsReader.read(DirbsSnapshot.parse(snap(formPage))!), isNull);
    });

    test('answer page → verbatim message and icon', () {
      final a = DirbsReader.fromHtml(box(resultPage))!;
      expect(
        a.message,
        'The device IMEI (356938035643809) is identified as duplicated/cloned. You may like to lodge a complaint '
        'via PTA CMS (https://complaint.pta.gov.pk/userlogin.aspx) for SIM pairing subject to '
        'verification/manufacturer confirmation.',
      );
      expect(a.icon, 'warning_512.png');
      expect(a.status, PtaStatus.cloned);
      expect(DirbsReader.fromHtml(resultPage), a);
    });

    test('answer page variants with the live icons', () {
      final ok = DirbsReader.fromHtml(answerPage('ok_512.png', 'IMEI is compliant (PTA Approved).'))!;
      expect(ok.icon, 'ok_512.png');
      expect(ok.status, PtaStatus.approved);
      final blocked = DirbsReader.fromHtml(answerPage('blocked_512.png', 'This IMEI is blocked.'))!;
      expect(blocked.status, PtaStatus.blocked);
      // Words PTA might use that we have never seen: the icon decides.
      expect(DirbsReader.fromHtml(answerPage('ok_512.png', 'Shukriya, sab theek.'))!.status, PtaStatus.approved);
      expect(DirbsReader.fromHtml(answerPage('blocked_512.png', 'Aap ka device band.'))!.status, PtaStatus.blocked);
    });

    test('empty or odd html never throws', () {
      expect(DirbsReader.fromHtml(''), isNull);
      expect(DirbsReader.fromHtml('<div class="seo-score-content">   </div>'), isNull);
      expect(DirbsReader.fromHtml('<<<not html'), isNull);
      expect(DirbsReader.fromHtml('<div class="seo-score-content"><img src="/img/alerts/ok_512.png"></div>'), isNull);
    });

    test('a verdict shown in a modal counts; validation notices do not', () {
      final modal = DirbsSnapshot.parse(snap(formPage, notice: 'This IMEI is blocked by PTA'))!;
      expect(DirbsReader.read(modal)?.status, PtaStatus.blocked);
      for (final n in ['IMEI is Required', 'IMEI length should be atleast 14 digits', 'Please verify the captcha']) {
        expect(DirbsReader.read(DirbsSnapshot.parse(snap(formPage, notice: n))!), isNull, reason: n);
      }
    });
  });

  group('DirbsSnapshot.parse', () {
    test('JSON object string (iOS, channel)', () {
      final s = DirbsSnapshot.parse(jsonEncode(snap(resultPage)))!;
      expect(s.hasForm, isFalse);
      expect(DirbsReader.read(s)!.status, PtaStatus.cloned);
    });

    test('double-encoded string (Android runJavaScriptReturningResult)', () {
      final s = DirbsSnapshot.parse(jsonEncode(jsonEncode(snap(resultPage))))!;
      expect(DirbsReader.read(s)!.icon, 'warning_512.png');
    });

    test('already-decoded map', () {
      expect(DirbsSnapshot.parse(snap(formPage))!.hasForm, isTrue);
    });

    test('no snapshot: null, empty, "null", quoted empty, other JSON', () {
      for (final raw in <Object?>[null, '', 'null', '""', jsonEncode(''), jsonEncode('null'), 'undefined']) {
        expect(DirbsSnapshot.parse(raw), isNull, reason: '$raw');
      }
      expect(DirbsSnapshot.parse('not json {'), isNull);
      expect(DirbsSnapshot.parse(42), isNull);
      expect(DirbsSnapshot.parse(true), isNull);
      expect(DirbsSnapshot.parse('[1,2]'), isNull);
      expect(DirbsSnapshot.parse('{"text": "IMEI is compliant"}'), isNull);
    });
  });

  group('DirbsSession', () {
    test('first load → form → sent → answer, and the form never counts', () {
      final s = DirbsSession();
      expect(s.step, DirbsStep.loading);
      expect(s.status, contains('khul rahi'));

      // The poll can fire mid-load: nothing changes, nothing is returned.
      expect(s.feed(jsonEncode(snap(formPage))), isNull);
      s.pageFinished();
      expect(s.feed(jsonEncode(jsonEncode(snap(formPage)))), isNull);
      expect(s.step, DirbsStep.form);
      expect(s.status, 'Captcha tick karein, phir Check dabayein');

      // Validation notice from the page shows up in the status line.
      expect(s.feed(snap(formPage, notice: 'IMEI is Required')), isNull);
      expect(s.status, 'PTA: IMEI is Required');

      // User taps Check: a navigation starts; the old page may still answer.
      s.pageStarted();
      expect(s.step, DirbsStep.sent);
      expect(s.feed(snap(formPage)), isNull);
      expect(s.step, DirbsStep.sent);

      s.pageFinished();
      final a = s.feed(jsonEncode(snap(resultPage)));
      expect(a, isNotNull);
      expect(a!.status, PtaStatus.cloned);
      expect(s.step, DirbsStep.done);
      expect(s.answer, a);
      // Reported once only.
      expect(s.feed(snap(resultPage)), isNull);
      s.pageStarted();
      expect(s.step, DirbsStep.done);
    });

    test('an answer is taken even if page-finished never fired', () {
      final s = DirbsSession();
      expect(s.feed(snap(resultPage))?.icon, 'warning_512.png');
    });

    test('expired or foreign page → lost', () {
      final s = DirbsSession()..pageFinished();
      s.feed({'ah': 1, 'form': false, 'html': '', 'notice': '', 'title': 'Page Expired'});
      expect(s.step, DirbsStep.lost);
      expect(s.status, contains('dobara'));
    });
  });

  group('DirbsAnswer', () {
    test('encode → decode keeps message and icon', () {
      const a = DirbsAnswer('IMEI is compliant', icon: 'ok_512.png');
      expect(DirbsAnswer.decode(a.encode()), a);
      expect(DirbsAnswer.decode(const DirbsAnswer('x').encode()).icon, isNull);
    });

    test('plain text (fakes, SMS) decodes as the message', () {
      expect(DirbsAnswer.decode('  IMEI is   compliant ').message, 'IMEI is compliant');
      expect(DirbsAnswer.decode('{not ours}').message, '{not ours}');
      expect(DirbsAnswer.decode('{"text": "no marker"}').message, '{"text": "no marker"}');
    });
  });

  group('scripts', () {
    test('fillImei only accepts 14-16 plain digits', () {
      expect(DirbsScript.fillImei('356938035643809'), contains("f.value = '356938035643809'"));
      expect(DirbsScript.fillImei("35693803564380'; alert(1); '"), isNull);
      expect(DirbsScript.fillImei('35 693803 564380 9'), isNull);
      expect(DirbsScript.fillImei('1234'), isNull);
      expect(DirbsScript.fillImei(''), isNull);
    });

    test('watcher posts through the channel, observes and polls', () {
      expect(DirbsScript.watcher, contains('window.ApprovedHai.postMessage'));
      expect(DirbsScript.watcher, contains('MutationObserver'));
      expect(DirbsScript.watcher, contains('setInterval(report, 700)'));
      expect(DirbsScript.watcher, contains('__ahWatching'));
      expect(DirbsScript.snapshot, contains('div.seo-score-content'));
    });

    test('scripts never touch the captcha or submit the form', () {
      for (final js in [
        DirbsScript.fillImei('356938035643809')!,
        DirbsScript.hideChrome,
        DirbsScript.watcher,
        DirbsScript.snapshot,
      ]) {
        final l = js.toLowerCase();
        expect(l, isNot(contains('recaptcha')));
        expect(l, isNot(contains('grecaptcha')));
        expect(l, isNot(contains('submit')));
        expect(l, isNot(contains('.click(')));
        expect(l, isNot(contains('iframe')));
      }
    });
  });
}

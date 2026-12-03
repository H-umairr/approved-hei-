import 'dart:convert';
import 'dart:io';

import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:approved_hai/app/repository/apis/dirbs_script.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:html/parser.dart' as html_parser;

void main() {
  // What `readResult` produces on the saved DIRBS result page, built the same way in Dart.
  late String payload;
  late String expectedText;

  setUpAll(() {
    final doc = html_parser.parse(File('test/fixtures/dirbs_result.html').readAsStringSync());
    final box = doc.querySelector('div.seo-score-content')!;
    final raw = box.querySelector('p.text')!.text;
    expectedText = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    final img = box.querySelector('img')!.attributes['src']!.split('/').last;
    payload = jsonEncode({'text': raw.trim(), 'img': img});
  });

  group('parseResult', () {
    test('JSON object string (iOS)', () {
      final msg = DirbsScript.parseResult(payload);
      expect(msg, expectedText);
      expect(msg, startsWith('The device IMEI (356938035643809) is identified as duplicated/cloned.'));
      expect(PtaStatus.fromMessage(msg!), PtaStatus.cloned);
    });

    test('double-encoded string (Android)', () {
      expect(DirbsScript.parseResult(jsonEncode(payload)), expectedText);
    });

    test('already-decoded map', () {
      expect(DirbsScript.parseResult({'text': '  IMEI is   compliant ', 'img': 'ok.png'}), 'IMEI is compliant');
    });

    test('no result: null, empty, "null", quoted empty', () {
      expect(DirbsScript.parseResult(null), isNull);
      expect(DirbsScript.parseResult(''), isNull);
      expect(DirbsScript.parseResult('null'), isNull);
      expect(DirbsScript.parseResult('""'), isNull);
      expect(DirbsScript.parseResult(jsonEncode('')), isNull);
      expect(DirbsScript.parseResult(jsonEncode('null')), isNull);
    });

    test('odd inputs never throw', () {
      expect(DirbsScript.parseResult('not json {'), isNull);
      expect(DirbsScript.parseResult(42), isNull);
      expect(DirbsScript.parseResult(true), isNull);
      expect(DirbsScript.parseResult('{"text": 5}'), isNull);
      expect(DirbsScript.parseResult('{"text": "   "}'), isNull);
      expect(DirbsScript.parseResult('[1,2]'), isNull);
      expect(DirbsScript.parseResult(jsonEncode(jsonEncode(jsonEncode(payload)))), isNull);
    });

    test('icon file name', () {
      expect(DirbsScript.parseIcon(payload), 'warning_512.png');
      expect(DirbsScript.parseIcon(jsonEncode(payload)), 'warning_512.png');
      expect(DirbsScript.parseIcon(null), isNull);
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

    test('scripts never touch the captcha or submit the form', () {
      for (final js in [DirbsScript.fillImei('356938035643809')!, DirbsScript.hideChrome, DirbsScript.readResult]) {
        expect(js.toLowerCase(), isNot(contains('recaptcha')));
        expect(js.toLowerCase(), isNot(contains('submit')));
        expect(js.toLowerCase(), isNot(contains('.click(')));
      }
    });
  });
}

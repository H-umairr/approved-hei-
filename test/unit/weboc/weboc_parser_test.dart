import 'dart:io';

import 'package:approved_hai/app/mvvm/model/duty_result.dart';
import 'package:approved_hai/app/mvvm/model/result.dart';
import 'package:approved_hai/app/repository/apis/weboc_parser.dart';
import 'package:flutter_test/flutter_test.dart';

String fixture(String name) => File('test/fixtures/$name').readAsStringSync();

void main() {
  late String found;
  late String notFound;

  setUpAll(() {
    found = fixture('weboc_found.html');
    notFound = fixture('weboc_not_found.html');
  });

  group('parse', () {
    test('found page gives total and every device row', () {
      final r = WebocParser.parse(found);
      expect(r, isA<Ok<DutyResult>>());
      final duty = r.valueOrNull! as DutyFound;
      expect(duty.totalText, 'PKR 5784.0000/-');
      expect(duty.totalPkr, 5784.0);
      expect(
        duty.device,
        const DeviceInfo(
          tac: '35693803',
          brand: 'Not Known',
          productDescription: 'Handheld',
          marketingName: 'N900',
          manufacturer: 'Nokia Corporation',
          model: 'N900',
        ),
      );
      expect(duty.device.displayName, 'Nokia N900');
    });

    test('not-found page gives DutyNotFound with the site message', () {
      final r = WebocParser.parse(notFound);
      expect(r.valueOrNull, const DutyNotFound('No Record Found.'));
    });

    test('page without total or status label is siteChanged', () {
      final mutated = found.replaceAll(WebocParser.totalId, 'Something_Else');
      final r = WebocParser.parse(mutated);
      expect(r.failureOrNull?.kind, FailureKind.siteChanged);
    });

    test('empty and garbage input are siteChanged, never a throw', () {
      expect(WebocParser.parse('').failureOrNull?.kind, FailureKind.siteChanged);
      expect(WebocParser.parse('<<<not html').failureOrNull?.kind, FailureKind.siteChanged);
    });

    test('total without a number keeps the text and a null amount', () {
      final odd = found.replaceAll('PKR 5784.0000/-', 'PKR -/-');
      final duty = WebocParser.parse(odd).valueOrNull! as DutyFound;
      expect(duty.totalText, 'PKR -/-');
      expect(duty.totalPkr, isNull);
    });
  });

  group('amount', () {
    test('reads numbers with commas and decimals', () {
      expect(WebocParser.amount('PKR 5784.0000/-'), 5784.0);
      expect(WebocParser.amount('PKR 98,674.50/-'), 98674.5);
      expect(WebocParser.amount('PKR 0/-'), 0);
      expect(WebocParser.amount('nothing'), isNull);
    });
  });

  group('hiddenFields', () {
    test('extracts the three ASP.NET fields', () {
      final f = WebocParser.hiddenFields(found)!;
      expect(f.viewState, startsWith('NY/4b1MBejvOsYc9'));
      expect(f.viewStateGenerator, 'AFFD74A6');
      expect(f.eventValidation, startsWith('dd1YM5PQ2wuLMP79'));
    });

    test('null when viewstate or event validation is missing', () {
      expect(WebocParser.hiddenFields('<html><body></body></html>'), isNull);
      final noValidation = found.replaceAll('id="__EVENTVALIDATION"', 'id="gone"');
      expect(WebocParser.hiddenFields(noValidation), isNull);
    });
  });

  group('isErrorPage', () {
    test('detects Error.aspx by URL or form action', () {
      expect(WebocParser.isErrorPage(url: Uri.parse('https://www.weboc.gov.pk/(S(x))/Error.aspx')), isTrue);
      expect(WebocParser.isErrorPage(html: '<form action="./Error.aspx?aspxerrorpath=/x"></form>'), isTrue);
      expect(WebocParser.isErrorPage(url: Uri.parse('https://www.weboc.gov.pk/Shared/X.aspx'), html: found), isFalse);
    });
  });
}

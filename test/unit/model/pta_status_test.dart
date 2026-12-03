import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  PtaStatus map(String m) => PtaStatus.fromMessage(m);

  test('verified DIRBS wording: duplicated/cloned → cloned', () {
    expect(
      map('The device IMEI (356938035643809) is identified as duplicated/cloned. You may like to lodge a complaint'),
      PtaStatus.cloned,
    );
    expect(map('Device is CLONED'), PtaStatus.cloned);
  });

  test('"non-compliant" is checked before "compliant"', () {
    expect(map('The device IMEI is non-compliant and will be blocked'), PtaStatus.nonCompliant);
    expect(map('Device is Non Compliant'), PtaStatus.nonCompliant);
    expect(map('device is not compliant'), PtaStatus.nonCompliant);
  });

  test('"NON COMPLAINT" misspelling → nonCompliant', () {
    expect(map('IMEI STATUS: NON COMPLAINT'), PtaStatus.nonCompliant);
    expect(map('non-complaint device'), PtaStatus.nonCompliant);
  });

  test('blocked, stolen, lost → blocked', () {
    expect(map('This IMEI is blocked'), PtaStatus.blocked);
    expect(map('Reported stolen'), PtaStatus.blocked);
    expect(map('Reported LOST by owner'), PtaStatus.blocked);
  });

  test('fraud → fraud', () {
    expect(map('Marked as fraud'), PtaStatus.fraud);
  });

  test('not registered / unregistered / valid without compliant → validUnregistered', () {
    expect(map('Device is not registered'), PtaStatus.validUnregistered);
    expect(map('Unregistered device'), PtaStatus.validUnregistered);
    expect(map('The IMEI is valid'), PtaStatus.validUnregistered);
  });

  test('compliant / approved → approved', () {
    expect(map('The device IMEI is compliant'), PtaStatus.approved);
    expect(map('Valid and Compliant'), PtaStatus.approved);
    expect(map('PTA approved'), PtaStatus.approved);
  });

  test('negated or partial words never read as good news', () {
    expect(map('IMEI is invalid'), PtaStatus.unknown);
    expect(map('Device not approved'), PtaStatus.unknown);
  });

  test('anything else → unknown with no stamp', () {
    expect(map('Something new from PTA'), PtaStatus.unknown);
    expect(map(''), PtaStatus.unknown);
    expect(PtaStatus.unknown.stamp, isEmpty);
  });

  group('real DIRBS / 8484 wordings', () {
    const cases = {
      'IMEI is compliant': PtaStatus.approved,
      'This IMEI is Compliant (PTA Approved)': PtaStatus.approved,
      'IMEI 356938035643809 is compliant (PTA Approved/Registered).': PtaStatus.approved,
      'The device IMEI (356938035643809) is compliant. Buy/sell at your own risk.': PtaStatus.approved,
      'The IMEI is valid, compliant and registered.': PtaStatus.approved,
      'IMEI is registered with PTA': PtaStatus.approved,
      'Valid IMEI. The device is not registered, please register within 60 days.': PtaStatus.validUnregistered,
      'This IMEI is valid but not registered. Pay the tax to register.': PtaStatus.validUnregistered,
      'The IMEI is valid and not yet registered; it will be blocked after 60 days': PtaStatus.validUnregistered,
      'IMEI is valid but not compliant': PtaStatus.nonCompliant,
      'The device IMEI is Non-compliant and will be blocked. Kindly register.': PtaStatus.nonCompliant,
      'Non compliant device, kindly do not purchase': PtaStatus.nonCompliant,
      'Non-PTA device': PtaStatus.nonCompliant,
      'This device will be blocked': PtaStatus.nonCompliant,
      'This IMEI is duplicated': PtaStatus.cloned,
      'This IMEI is duplicated/cloned and will be blocked': PtaStatus.cloned,
      'The device IMEI (356938035643809) is identified as duplicated/cloned. You may like to lodge a complaint':
          PtaStatus.cloned,
      'This IMEI is reported stolen/lost and is blocked': PtaStatus.blocked,
      'This IMEI has been blocked by PTA': PtaStatus.blocked,
      'IMEI is blacklisted': PtaStatus.blocked,
      'Device is not blocked and is compliant': PtaStatus.approved,
    };
    for (final e in cases.entries) {
      test(e.key, () => expect(map(e.key), e.value));
    }
  });

  group('result icon', () {
    PtaStatus withIcon(String m, String icon) => PtaStatus.fromMessage(m, icon: icon);

    test('live icons decide when the words match nothing', () {
      expect(withIcon('Shukriya', 'ok_512.png'), PtaStatus.approved);
      expect(withIcon('Shukriya', 'https://dirbs.pta.gov.pk/img/alerts/blocked_512.png'), PtaStatus.blocked);
      expect(withIcon('Shukriya', 'warning_512.png'), PtaStatus.unknown);
      expect(withIcon('Shukriya', 'something_new.png'), PtaStatus.unknown);
    });

    test('words win over the icon', () {
      expect(withIcon('identified as duplicated/cloned', 'warning_512.png'), PtaStatus.cloned);
      expect(withIcon('IMEI is non-compliant', 'warning_512.png'), PtaStatus.nonCompliant);
      expect(withIcon('IMEI is compliant', 'ok_512.png'), PtaStatus.approved);
    });

    test('a warning or blocked icon vetoes a green stamp', () {
      expect(withIcon('IMEI is compliant', 'warning_512.png'), PtaStatus.unknown);
      expect(withIcon('IMEI is compliant', 'blocked_512.png'), PtaStatus.unknown);
    });

    test('guessed names', () {
      expect(withIcon('', 'success.png'), PtaStatus.approved);
      expect(withIcon('', 'error_512.png'), PtaStatus.blocked);
      expect(withIcon('', 'non_compliant.png'), PtaStatus.blocked);
      expect(withIcon('', ''), PtaStatus.unknown);
    });
  });

  test('stamps and moods follow spec §5.4', () {
    expect(PtaStatus.cloned.stamp, 'CLONED');
    expect(PtaStatus.nonCompliant.stamp, 'BLOCK HOGA');
    expect(PtaStatus.validUnregistered.stamp, 'TAX BAQI');
    expect(PtaStatus.approved.mood, BilloMood.happy);
    expect(PtaStatus.validUnregistered.mood, BilloMood.worried);
    expect(PtaStatus.unknown.mood, BilloMood.thinking);
    expect(
      [PtaStatus.cloned, PtaStatus.blocked, PtaStatus.fraud, PtaStatus.nonCompliant].every((s) => s.isBad),
      isTrue,
    );
    expect(PtaStatus.approved.isBad, isFalse);
  });
}

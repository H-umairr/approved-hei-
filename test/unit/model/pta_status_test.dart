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

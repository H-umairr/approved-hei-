import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const valid = '356938035643809';
  const valid2 = '490154203237518';

  group('isValid', () {
    test('15 digits passing Luhn', () {
      expect(Imei.isValid(valid), isTrue);
      expect(Imei.isValid(valid2), isTrue);
    });

    test('bad check digit fails', () {
      expect(Imei.isValid('356938035643808'), isFalse);
    });

    test('14 and 16 digits are rejected', () {
      expect(Imei.isValid('35693803564380'), isFalse);
      expect(Imei.isValid('3569380356438090'), isFalse);
    });

    test('non-digits are rejected', () {
      expect(Imei.isValid('35693803564380X'), isFalse);
      expect(Imei.luhn(''), isFalse);
    });
  });

  group('clean', () {
    test('labelled, dashed input cleans to a valid IMEI', () {
      final c = Imei.clean('IMEI1: 35-693803-564380-9');
      expect(c, valid);
      expect(Imei.isValid(c), isTrue);
    });

    test('a label without a slot number keeps every digit', () {
      expect(Imei.clean('IMEI 356938035643809'), valid);
      expect(Imei.clean('IMEI: 356938035643809'), valid);
      expect(Imei.clean('IMEI(2): 49 015420 323751 8'), valid2);
      expect(Imei.clean('IMEI 2 490154203237518'), valid2);
    });

    test('spaces and slashes are stripped', () {
      expect(Imei.clean(' 35 693803/564380 9 '), valid);
    });
  });

  group('hint', () {
    test('short, long, bad and good', () {
      expect(Imei.hint(''), isNull);
      expect(Imei.hint('3569'), contains('15 digit chahiye'));
      expect(Imei.hint('3569380356438090'), isNotNull);
      expect(Imei.hint('356938035643808'), 'Number galat lag raha hai');
      expect(Imei.hint(valid), isNull);
    });
  });

  group('findAll', () {
    test('two labelled IMEI lines give both, in order', () {
      expect(Imei.findAll('IMEI1: 35 693803 564380 9\nIMEI2: 49 015420 323751 8'), [valid, valid2]);
    });

    test('two bare IMEI lines joined by a newline give both', () {
      expect(Imei.findAll('$valid\n$valid2'), [valid, valid2]);
    });

    test('label digits never glue onto the number', () {
      expect(Imei.findAll('IMEI1 $valid IMEI2 $valid2'), [valid, valid2]);
    });

    test('repeats are dropped', () {
      expect(Imei.findAll('$valid $valid'), [valid]);
    });

    test('MEID-like 14-hex, S/N and invalid numbers are ignored', () {
      const box = 'MEID: A0000012345678\nMEID: 35693803564380\nS/N: R58N12345678\nIMEI: 356938035643808';
      expect(Imei.findAll(box), isEmpty);
      expect(Imei.findAll('MEID 35693803564380\nIMEI $valid'), [valid]);
    });
  });

  group('display', () {
    test('format groups as 2-6-6-1', () {
      expect(Imei.format(valid), '35 693803 564380 9');
      expect(Imei.format('3569'), '35 69');
    });

    test('mask keeps the first 4 and last 3', () {
      expect(Imei.mask(valid), '3569 •••• •••• 809');
      expect(Imei.mask('1234'), '1234');
    });
  });
}

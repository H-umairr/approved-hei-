import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:approved_hai/app/services/ocr_normaliser.dart';
import 'package:flutter_test/flutter_test.dart';

/// Appends the Luhn check digit to 14 digits.
String withCheck(String fourteen) {
  for (var d = 0; d <= 9; d++) {
    if (Imei.isValid('$fourteen$d')) return '$fourteen$d';
  }
  throw StateError('no check digit');
}

void main() {
  final a = withCheck('35693803564380'); // 356938035643809
  final b = withCheck('35693803564381');
  final c = withCheck('86012345678901');

  group('fixConfusables', () {
    test('fixes look-alikes inside a digit-heavy run', () {
      expect(OcrNormaliser.fixConfusables('3569380356438O9'), '356938035643809');
      expect(OcrNormaliser.fixConfusables('35693B035643809'), '356938035643809');
      expect(OcrNormaliser.fixConfusables('3S6938O3S643809'), '356938035643809');
      expect(
        OcrNormaliser.fixConfusables('356938O35643Z0l'),
        '35693803564320'
        '1',
      );
    });

    test('leaves words and label letters alone', () {
      expect(OcrNormaliser.fixConfusables('SOLID BOX'), 'SOLID BOX');
      expect(OcrNormaliser.fixConfusables('IMEI 3569380356438O9 SERIAL'), 'IMEI 356938035643809 SERIAL');
      expect(OcrNormaliser.fixConfusables('BIOS 12'), 'BIOS 12');
    });

    test('does not touch runs with too many letters', () {
      expect(OcrNormaliser.fixConfusables('SOS 123 IOB'), 'SOS 123 IOB');
      expect(OcrNormaliser.fixConfusables('12OOIISSBB'), '12OOIISSBB');
    });
  });

  group('candidates', () {
    test('accepts spaces, dashes, slashes and dots between digits', () {
      expect(OcrNormaliser.candidates('35 693803 564380 9'), [a]);
      expect(OcrNormaliser.candidates('35-693803-564380-9'), [a]);
      expect(OcrNormaliser.candidates('35/693803/564380/9'), [a]);
      expect(OcrNormaliser.candidates('35.693803.564380.9'), [a]);
      expect(OcrNormaliser.candidates(a), [a]);
    });

    test('reads through OCR confusions', () {
      expect(OcrNormaliser.candidates('IMEI: 3569380356438O9'), [a]);
    });

    test('requires 15 digits and a Luhn pass', () {
      expect(OcrNormaliser.candidates('35693803564380'), isEmpty); // 14
      expect(OcrNormaliser.candidates('356938035643808'), isEmpty); // bad check digit
      expect(OcrNormaliser.candidates('${a}1'), isEmpty); // 16 digits, IMEISV-like
      expect(OcrNormaliser.candidates('89920${a}12'), isEmpty); // ICCID-length run
    });

    test('splits an SV suffix and finds two numbers on one line', () {
      expect(OcrNormaliser.candidates('$a/01'), [a]);
      expect(OcrNormaliser.candidates('$a $b'), [a, b]);
    });
  });

  group('parseLines', () {
    test('pairs numbers with IMEI1 / IMEI2 labels', () {
      final r = OcrNormaliser.parseText('IMEI2: $b\nIMEI1: $a');
      expect([for (final x in r) (x.imei, x.slot)], [(a, 1), (b, 2)]);
      expect(r.every((x) => x.labelled), isTrue);
    });

    test('understands IMEI (SIM 2) and IMEI 1 spellings', () {
      final r = OcrNormaliser.parseText('IMEI (SIM 2) $b\nIMEI 1 $a');
      expect([for (final x in r) (x.imei, x.slot)], [(a, 1), (b, 2)]);
    });

    test('a label alone on a line labels the next line', () {
      final r = OcrNormaliser.parseText('IMEI2\n$b\nIMEI1\n$a');
      expect([for (final x in r) (x.imei, x.slot)], [(a, 1), (b, 2)]);
    });

    test('pairs by position when lines come out of order', () {
      final r = OcrNormaliser.parseLines([
        OcrLine(b, left: 120, top: 200, width: 300, height: 30),
        const OcrLine('IMEI1', left: 10, top: 100, width: 80, height: 30),
        OcrLine(a, left: 120, top: 102, width: 300, height: 30),
        const OcrLine('IMEI2', left: 10, top: 198, width: 80, height: 30),
      ]);
      expect([for (final x in r) (x.imei, x.slot)], [(a, 1), (b, 2)]);
    });

    test('unlabelled numbers fill free slots in reading order', () {
      final r = OcrNormaliser.parseText('$a\nIMEI2: $b\n$c');
      expect([for (final x in r) (x.imei, x.slot)], [(a, 1), (b, 2), (c, null)]);
    });

    test('ignores MEID, EID, S/N, serial and ICCID lines', () {
      final r = OcrNormaliser.parseText('MEID: $c\nEID $b\nS/N: $b\nSerial No: $c\nICCID: $c\nIMEI: $a');
      expect([for (final x in r) x.imei], [a]);
    });

    test('a MEID label alone hides the next line', () {
      final r = OcrNormaliser.parseText('MEID\n$c\nIMEI\n$a');
      expect([for (final x in r) x.imei], [a]);
    });

    test('IMEISV is not read as an IMEI label', () {
      expect(OcrNormaliser.parseText('IMEISV: $a'), isEmpty);
    });

    test('mixed labels on one line keep each number with its own label', () {
      final r = OcrNormaliser.parseText('IMEI1: $a MEID: $c');
      expect([for (final x in r) x.imei], [a]);
    });

    test('repeats collapse to one entry', () {
      final r = OcrNormaliser.parseText('$a\nIMEI1 $a');
      expect(r, hasLength(1));
      expect(r.single.slot, 1);
    });
  });

  group('FrameVoter', () {
    test('accepts a value after three consecutive frames', () {
      final v = FrameVoter();
      expect(v.add([a]), isEmpty);
      expect(v.add([a]), isEmpty);
      expect(v.add([a]), [a]);
      expect(v.accepted, {a});
      expect(v.add([a]), isEmpty, reason: 'accepted only once');
    });

    test('a frame without the value resets its streak', () {
      final v = FrameVoter();
      v.add([a]);
      v.add([a]);
      v.add(const []);
      expect(v.streakOf(a), 0);
      expect(v.add([a]), isEmpty);
      expect(v.add([a]), isEmpty);
      expect(v.add([a]), [a]);
    });

    test('tracks several values independently', () {
      final v = FrameVoter();
      v.add([a, b]);
      v.add([a, b]);
      expect(v.add([a, c]), [a]);
      expect(v.streakOf(b), 0);
      expect(v.streakOf(c), 1);
    });

    test('reset forgets everything', () {
      final v = FrameVoter(needed: 1);
      expect(v.add([a]), [a]);
      v.reset();
      expect(v.accepted, isEmpty);
      expect(v.add([a]), [a]);
    });
  });
}

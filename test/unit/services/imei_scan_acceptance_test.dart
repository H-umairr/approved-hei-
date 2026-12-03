import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:approved_hai/app/mvvm/view_model/scan/scan_view_model.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';
import 'package:approved_hai/app/services/ocr_normaliser.dart';
import 'package:approved_hai/app/services/sound_service.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_scan_source.dart';

String withCheck(String fourteen) {
  for (var d = 0; d <= 9; d++) {
    if (Imei.isValid('$fourteen$d')) return '$fourteen$d';
  }
  throw StateError('no check digit');
}

/// A 15-digit value that fails Luhn.
String broken(String valid) => '${valid.substring(0, 14)}${(int.parse(valid[14]) + 1) % 10}';

List<Offset> box(double l, double t, double r, double b) => [Offset(l, t), Offset(r, t), Offset(r, b), Offset(l, b)];

void main() {
  final a = withCheck('35693803564380'); // IMEI 1 on the box
  final b = withCheck('35693803564381'); // IMEI 2 on the box

  group('BarcodeImei.extract', () {
    test('a plain 15-digit Luhn-valid Code-128 value is an IMEI', () {
      expect(BarcodeImei.extract(a), [(imei: a, slot: null)]);
      expect(BarcodeImei.extract(' $a\n'), [(imei: a, slot: null)]);
    });

    test('non-IMEI barcodes are ignored', () {
      expect(BarcodeImei.extract('8964000123457'), isEmpty, reason: 'EAN-13 product code');
      expect(BarcodeImei.extract('${a}01'), isEmpty, reason: '17 digits');
      expect(BarcodeImei.extract('3569380356438012'), isEmpty, reason: '16-digit IMEISV');
      expect(BarcodeImei.extract(a.substring(0, 14)), isEmpty, reason: '14-digit MEID');
      expect(BarcodeImei.extract(broken(a)), isEmpty, reason: 'fails Luhn');
      expect(BarcodeImei.extract('R58N21ABCDE'), isEmpty, reason: 'alphanumeric serial');
      expect(BarcodeImei.extract('8992042306182500131'), isEmpty, reason: 'ICCID is never cut down to 15');
      expect(BarcodeImei.extract(null), isEmpty);
      expect(BarcodeImei.extract(''), isEmpty);
    });

    test('a QR / DataMatrix label yields both IMEIs with their slots', () {
      expect(BarcodeImei.extract('IMEI1:$a\nIMEI2:$b'), [(imei: a, slot: 1), (imei: b, slot: 2)]);
      expect(BarcodeImei.extract('IMEI(SIM 2): $b; IMEI(SIM 1): $a'), [(imei: b, slot: 2), (imei: a, slot: 1)]);
      expect(BarcodeImei.extract('IMEI 1 $a,IMEI 2 $b'), [(imei: a, slot: 1), (imei: b, slot: 2)]);
      expect(BarcodeImei.extract('Model: X1 IMEI $a'), [(imei: a, slot: null)]);
    });

    test('labelled non-IMEI numbers inside a payload are skipped', () {
      expect(BarcodeImei.extract('S/N:$b IMEI:$a'), [(imei: a, slot: null)]);
      expect(BarcodeImei.extract('IMEISV:$b;MEID:$b;IMEI1:$a'), [(imei: a, slot: 1)]);
      expect(BarcodeImei.extract('IMEI1:$a;IMEI2:${broken(b)}'), [(imei: a, slot: 1)]);
    });
  });

  group('BarcodeImei.fromFrame (immediate accept)', () {
    test('one frame with one IMEI barcode is accepted at once, with its box', () {
      final out = BarcodeImei.fromFrame([
        RawCode(a, corners: box(100, 400, 700, 520)),
      ], imageSize: const Size(1080, 1920));
      expect(out, hasLength(1));
      expect(out.single.imei, a);
      expect(out.single.slot, isNull);
      expect(out.single.bounds, const Rect.fromLTRB(100, 400, 700, 520));
      expect(out.single.imageSize, const Size(1080, 1920));
    });

    test('EAN-13 and serial barcodes next to the IMEI are ignored', () {
      final out = BarcodeImei.fromFrame([
        RawCode('8964000123457', corners: box(0, 0, 300, 80)),
        RawCode('R58N21ABCDE', corners: box(0, 100, 300, 180)),
        RawCode(a, corners: box(0, 200, 600, 280)),
      ]);
      expect(out.map((d) => d.imei), [a]);
    });

    test('a frame with nothing usable yields nothing', () {
      expect(BarcodeImei.fromFrame([const RawCode('8964000123457'), const RawCode(null)]), isEmpty);
    });

    test('dual-SIM box: both bars in one frame → IMEI 1 is the upper one', () {
      // The lower bar is reported first; reading order still decides.
      final out = BarcodeImei.fromFrame([
        RawCode(b, corners: box(80, 700, 900, 800)),
        RawCode(a, corners: box(80, 500, 900, 600)),
      ]);
      final slots = {for (final d in out) d.imei: d.slot};
      expect(slots, {a: 1, b: 2});
    });

    test('labels beat reading order', () {
      final out = BarcodeImei.fromFrame([RawCode('IMEI2:$b', corners: box(0, 0, 100, 100)), RawCode(a)]);
      final slots = {for (final d in out) d.imei: d.slot};
      expect(slots, {b: 2, a: 1});
    });

    test('the same IMEI twice in a frame is one detection', () {
      expect(BarcodeImei.fromFrame([RawCode(a), RawCode('IMEI1:$a')]).single.slot, 1);
    });
  });

  group('OcrFrameGate (3-frame rule)', () {
    test('a number is accepted only on the third agreeing frame and then stays', () {
      final gate = OcrFrameGate();
      final frame = OcrNormaliser.parseText('IMEI: $a');
      expect(gate.add(frame), isEmpty);
      expect(gate.add(frame), isEmpty);
      expect(gate.add(frame).map((h) => h.imei), [a]);
      expect(gate.add(frame).map((h) => h.imei), [a], reason: 'keeps coming back for the lock-on frame');
    });

    test('a frame that misses the number resets its streak', () {
      final gate = OcrFrameGate();
      final frame = OcrNormaliser.parseText('IMEI: $a');
      gate
        ..add(frame)
        ..add(frame)
        ..add(const []);
      expect(gate.add(frame), isEmpty);
      expect(gate.add(frame), isEmpty);
      expect(gate.add(frame), hasLength(1));
    });

    test('a misread that flickers between frames is never accepted', () {
      final gate = OcrFrameGate();
      final misread = OcrNormaliser.parseText('IMEI: ${withCheck('35693803564382')}');
      final good = OcrNormaliser.parseText('IMEI: $a');
      for (var i = 0; i < 4; i++) {
        expect(gate.add(misread).map((h) => h.imei), isNot(contains(a)));
        expect(gate.add(good), isEmpty);
      }
    });

    test('dual IMEI label: both accepted together, with slots', () {
      final gate = OcrFrameGate();
      final frame = OcrNormaliser.parseText('IMEI1: $a\nIMEI2: $b');
      gate
        ..add(frame)
        ..add(frame);
      expect({for (final h in gate.add(frame)) h.imei: h.slot}, {a: 1, b: 2});
    });
  });

  group('ScanViewModel.placeSingle', () {
    test('first IMEI without a hint takes IMEI 1, the next IMEI 2, a third is dropped', () {
      var found = ScanViewModel.placeSingle(const [], a, null)!;
      found = ScanViewModel.placeSingle(found, b, null)!;
      expect({for (final f in found) f.imei: f.slot}, {a: 1, b: 2});
      expect(ScanViewModel.placeSingle(found, withCheck('35693803564382'), null), isNull);
      expect(ScanViewModel.placeSingle(found, a, null), isNull, reason: 'duplicate');
    });

    test('IMEI 2 seen alone first is moved when a frame shows which is which', () {
      var found = ScanViewModel.placeSingle(const [], b, null)!; // arrival order: "IMEI 1"
      expect(found.single.slot, 1);
      found = ScanViewModel.placeSingle(found, a, 1)!; // the frame with both bars
      found = ScanViewModel.placeSingle(found, b, 2) ?? found;
      expect({for (final f in found) f.imei: f.slot}, {a: 1, b: 2});
      expect(found.every((f) => f.sure), isTrue);
    });

    test('a sure slot is never taken over', () {
      var found = ScanViewModel.placeSingle(const [], a, 1)!;
      found = ScanViewModel.placeSingle(found, b, 1)!;
      expect({for (final f in found) f.imei: f.slot}, {a: 1, b: 2});
    });
  });

  group('ScanViewModel with a camera source', () {
    late ProviderContainer container;
    late FakeScanSourceFactory fake;
    final beeps = <Sfx>[];

    setUp(() {
      TestWidgetsFlutterBinding.ensureInitialized();
      HapticService.enabled = false;
      beeps.clear();
      SoundService.debugOnPlay = beeps.add;
      fake = FakeScanSourceFactory();
      container = ProviderContainer(overrides: [imeiScanSourceFactoryProvider.overrideWithValue(fake)]);
      container.listen(scanViewModelProvider(false), (_, _) {});
    });

    tearDown(() {
      SoundService.debugOnPlay = null;
      container.dispose();
    });

    ScanState read() => container.read(scanViewModelProvider(false));
    Future<void> flush() => Future<void>.delayed(Duration.zero);

    test('one barcode detection becomes a chip at once, with one beep', () async {
      await container.read(scanViewModelProvider(false).notifier).start();
      expect(read().camera, CameraState.running);
      expect(fake.last!.kind, ScanSourceKind.barcode);

      fake.last!.emit(ImeiDetection(a, bounds: const Rect.fromLTWH(0, 0, 10, 10), imageSize: const Size(100, 100)));
      await flush();
      expect(read().found.map((f) => f.imei), [a]);
      expect(read().lock?.imei, a);
      expect(read().accepted, 1);
      expect(beeps, [Sfx.scanBeep]);

      // Still in view: no second chip, no second beep.
      fake.last!.emit(ImeiDetection(a));
      await flush();
      expect(read().found, hasLength(1));
      expect(beeps, [Sfx.scanBeep]);
    });

    test('dual IMEI: both chips, labelled from the frame', () async {
      await container.read(scanViewModelProvider(false).notifier).start();
      fake.last!
        ..emit(ImeiDetection(b, slot: 2))
        ..emit(ImeiDetection(a, slot: 1));
      await flush();
      expect([for (final f in read().found) f.label], ['IMEI 1', 'IMEI 2']);
      expect([for (final f in read().found) f.imei], [a, b]);
      expect(read().selectedImeis, [a, b]);
    });

    test('an invalid value never becomes a chip', () async {
      await container.read(scanViewModelProvider(false).notifier).start();
      fake.last!.emit(ImeiDetection(broken(a)));
      await flush();
      expect(read().found, isEmpty);
      expect(beeps, isEmpty);
    });

    test('pause releases the camera, resume restarts the same owner', () async {
      final vm = container.read(scanViewModelProvider(false).notifier);
      await vm.start();
      final source = fake.last!;
      await vm.pause();
      expect(source.stops, 1);
      await vm.resume();
      expect(source.starts, 2);
      expect(fake.created, hasLength(1), reason: 'no second camera owner');
    });

    test('tap-to-focus and pinch zoom reach the live source', () async {
      final vm = container.read(scanViewModelProvider(false).notifier);
      await vm.start();
      expect(await vm.focusAt(const Offset(10, 20), const Size(100, 200)), isTrue);
      expect(fake.last!.focusPoints, [const Offset(10, 20)]);
      expect(await vm.setZoom(1.4), 1.0);
      expect(vm.zoom, 1.0);
    });
  });
}

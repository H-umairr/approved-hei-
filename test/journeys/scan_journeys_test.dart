import 'package:approved_hai/app/mvvm/view/batch/batch_view.dart';
import 'package:approved_hai/app/mvvm/view/result/result_view.dart';
import 'package:approved_hai/app/mvvm/view/scan/scan_view.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';
import 'package:approved_hai/app/services/ocr_normaliser.dart';

import 'harness.dart';

/// Spec §9.3 scanner journeys: 3 and 11–14.
void main() {
  final second = imeiFrom('35693803564381');

  Future<void> openScanner(Journey j, WidgetTester t) async {
    await j.tapText(t, 'Scan', frames: 6);
    expect(find.byType(ScanView), findsOneWidget);
  }

  testWidgets('J3 Hall Road shopkeeper: 20 boxes batch-scanned, requests ≥ 3 s apart, all resolve', (t) async {
    final j = Journey();
    await j.boot(t);
    final boxes = [for (var i = 0; i < 20; i++) imeiFrom('3569380356${(4000 + i).toString()}')];

    await j.tapText(t, 'Batch scan');
    expect(find.byType(BatchView), findsOneWidget);
    await j.tapText(t, 'Scan karein', frames: 6);
    for (final b in boxes) {
      j.scan.last!.emit(ImeiDetection(b));
      await j.settle(t, 1);
    }
    await j.tapText(t, 'Done', frames: 8);

    await j.tapText(t, 'Sab check karein', frames: 60);
    expect(j.weboc.posts.toSet(), boxes.toSet());
    expect(find.text('Pending'), findsNothing);
    // One wait per request after the first, each topping the gap up to 3 s.
    expect(j.queueGaps, hasLength(boxes.length - 1));
    expect(j.queueGaps.every((g) => g <= const Duration(seconds: 3) && g > Duration.zero), isTrue);
    final rows = await j.run(t, () => j.repo.watchHistory().first);
    expect(rows.where((r) => r.batchId != null), hasLength(20));
  });

  testWidgets('J11 dual-SIM box: OCR finds IMEI1 and IMEI2 → two chips → both checked', (t) async {
    final j = Journey();
    await j.boot(t);
    await openScanner(j, t);
    await j.tapText(t, 'Text', frames: 4);
    expect(j.scan.last!.kind, ScanSourceKind.text);

    final found = OcrNormaliser.parseText('IMEI1: $kN900\nIMEI2: $second\nS/N: R58N12ABCDE');
    expect(found.map((f) => f.imei), [kN900, second]);
    for (final f in found) {
      j.scan.last!.emit(ImeiDetection(f.imei, slot: f.slot));
    }
    await j.settle(t, 4);
    expect(find.text('IMEI 1'), findsOneWidget);
    expect(find.text('IMEI 2'), findsOneWidget);

    await j.tapText(t, 'Check karein', frames: 20);
    expect(j.weboc.posts, [kN900, second]);
    expect(find.byType(ResultView), findsOneWidget);
    expect(await j.run(t, () => j.repo.watchHistory().first), hasLength(2));
  });

  testWidgets('J12 dim shop: torch toggles; OCR accepts a number only after 3 matching frames', (t) async {
    final j = Journey();
    await j.boot(t);
    await openScanner(j, t);
    await j.tapKey(t, 'scan-torch', frames: 3);
    expect(j.scan.last!.torchOn, isTrue);
    await j.tapKey(t, 'scan-torch', frames: 3);
    expect(j.scan.last!.torchOn, isFalse);

    final voter = FrameVoter();
    final blurry = OcrNormaliser.parseText('IMEI: 3569 38O3 5643 8O9').map((f) => f.imei);
    expect(voter.add(blurry), isEmpty);
    expect(voter.add(const []), isEmpty, reason: 'a frame without it resets the streak');
    expect(voter.add(blurry), isEmpty);
    expect(voter.add(blurry), isEmpty);
    expect(voter.add(blurry), [kN900]);
  });

  testWidgets('J13 screenshot sender: gallery image of *#06# → confirm → result', (t) async {
    final j = Journey();
    j.scan
      ..picked = '/tmp/screenshot.png'
      ..analysis = [const ImeiDetection(kN900, slot: 1)];
    await j.boot(t);
    await openScanner(j, t);
    await j.tapText(t, 'Gallery', frames: 6);
    expect(find.text(Imei.format(kN900)), findsWidgets);
    await j.tapText(t, 'Check karein', frames: 20);
    expect(find.byType(ResultView), findsOneWidget);
    expect(j.weboc.posts, [kN900]);
  });

  testWidgets('J14 camera denied: inline card, manual entry still checks', (t) async {
    final j = Journey();
    j.scan.granted = false;
    await j.boot(t);
    await openScanner(j, t);
    expect(find.text('IMEI scan karne ke liye camera chahiye'), findsOneWidget);
    await j.tapText(t, 'Settings kholein', frames: 3);
    expect(j.scan.settingsOpened, 1);
    await t.enterText(find.byKey(const ValueKey('scan-manual-field')), kN900);
    await j.settle(t, 3);
    await t.tap(find.text('Check karein').first);
    await j.settle(t, 20);
    expect(find.byType(ResultView), findsOneWidget);
  });
}

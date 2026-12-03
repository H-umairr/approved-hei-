// Dev preview: captures raw app screens to build/preview/ for visual review.
//   flutter test tool/preview/preview_screens_test.dart
//   PREVIEW=home flutter test tool/preview/preview_screens_test.dart
import 'dart:io';

import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';

import '../store/src/store_canvas.dart';
import '../store/src/store_world.dart';

const _logical = Size(390, 844);
const _dpr = 1.5;

typedef Drive = Future<void> Function(StoreJourney j, WidgetTester t);

final screens = <String, Drive>{
  'home': (j, t) async {},
  'home_dark': (j, t) async {},
  'batch': (j, t) async {
    await j.tapText(t, 'Batch scan');
    await j.settle(t, 10);
  },
  'batch_rows': (j, t) async {
    await j.tapText(t, 'Batch scan');
    await j.tapText(t, 'Scan karein', frames: 6);
    for (final imei in demoImeis.take(3)) {
      j.scan.last!.emit(ImeiDetection(imei));
      await j.settle(t, 1);
    }
    await j.tapText(t, 'Done', frames: 8);
    await j.settle(t, 10);
  },
  'settings': (j, t) async {
    await j.push(t, AppRoutes.settings, frames: 12);
  },
  'developer': (j, t) async {
    await j.push(t, AppRoutes.developer, frames: 20);
  },
  'result': (j, t) async {
    j.dirbs.say(kCompliant);
    await j.checkFromHome(t, demoImeis[0]);
    await j.checkPta(t);
    await j.settle(t, 20);
  },
  'calculator': (j, t) async {
    await j.push(t, AppRoutes.calculator);
    await j.settle(t, 10);
  },
  'history': (j, t) async {
    await j.go(t, AppRoutes.history, frames: 16);
  },
};

void main() {
  setUpAll(loadAllFonts);
  final only = Platform.environment['PREVIEW'];
  for (final MapEntry(key: name, value: drive) in screens.entries) {
    if (only != null && !only.split(',').contains(name)) continue;
    testWidgets('preview $name', (t) async {
      await t.runAsync(loadAllFonts);
      final j = StoreJourney();
      final dark = name.endsWith('_dark');
      await j.boot(
        t,
        sound: false,
        hapticsOn: false,
        prefsValues: {'theme_mode': dark ? 'dark' : 'light', 'notif_asked': true},
      );
      t.view.physicalSize = _logical * _dpr;
      t.view.devicePixelRatio = _dpr;
      t.view.padding = const FakeViewPadding(top: 28 * _dpr, bottom: 16 * _dpr);
      t.view.viewPadding = const FakeViewPadding(top: 28 * _dpr, bottom: 16 * _dpr);
      await j.settle(t, 6);
      await drive(j, t);
      await j.settle(t, 14);
      final view = t.binding.renderViews.first;
      final app = (await t.runAsync(() => captureView(view)))!;
      await t.runAsync(() => writePng('build/preview/$name.png', app));
      t.takeException();
    });
  }
}

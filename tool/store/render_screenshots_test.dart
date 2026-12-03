// Renders the Google Play phone screenshots from the app's REAL screens (the
// journey harness: real app, faked network/camera, demo data), real fonts,
// framed with Roman-Urdu/English captions.
//
//   flutter test tool/store/render_screenshots_test.dart
//   STORE_SHOT=03 flutter test tool/store/render_screenshots_test.dart   # one shot
//
// (tool/store/build_store.sh runs this, the brand assets and the packaging.)
// Output: store/assets/ (see store/README.md).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/services/imei_scan_source.dart';

import 'src/store_canvas.dart';
import 'src/store_world.dart';

const _out = 'store/assets';

// ---- screenshot geometry (1440 × 2560 canvas, 9:16) ---------------------------

const _canvasW = 1440;
const _canvasH = 2560;

/// The app is laid out at this logical size (a typical 20:9 Android phone
/// viewport) and rendered at [_dpr], so it lands 1:1 in the frame.
const _appLogical = Size(390, 800);
const _dpr = 2.3;
const _statusBar = 28.0; // logical
const _gestureBar = 16.0; // logical

class Shot {
  const Shot(this.id, this.kicker, this.title, this.subtitle, this.drive, {this.fallback});

  final String id;
  final String kicker;

  /// Roman Urdu headline; *starred* words are lime.
  final String title;

  /// English line under it.
  final String subtitle;

  /// Puts the app on the screen to capture.
  final Future<void> Function(StoreJourney j, WidgetTester t) drive;

  /// Used when [drive] throws [MissingFeature] (a screen not built yet), so
  /// the store never shows a caption the app can't back up.
  final Shot? fallback;
}

class MissingFeature implements Exception {
  const MissingFeature(this.what);
  final String what;
  @override
  String toString() => 'MissingFeature($what)';
}

Future<void> _checkApproved(StoreJourney j, WidgetTester t, String imei) async {
  j.dirbs.say(kCompliant);
  await j.checkFromHome(t, imei);
  await j.checkPta(t);
  await j.settle(t, 20);
}

/// Scrolls every vertical list back to the top (taps scroll things into view).
Future<void> _scrollTop(StoreJourney j, WidgetTester t) async {
  for (final e in find.byType(Scrollable).evaluate()) {
    final state = (e as StatefulElement).state as ScrollableState;
    if (state.position.axis == Axis.vertical && state.position.pixels > 0) state.position.jumpTo(0);
  }
  await j.settle(t, 6);
}

Future<void> _scrollTo(StoreJourney j, WidgetTester t, Finder f, {double alignment = 0.15}) async {
  if (f.evaluate().isEmpty) return;
  await t.ensureVisible(f.first);
  await j.settle(t, 4);
  // Prefer showing the section near the top of the screen.
  final ctx = f.first.evaluate().first;
  await Scrollable.ensureVisible(ctx, alignment: alignment);
  await j.settle(t, 6);
}

final shots = <Shot>[
  Shot(
    '01-pta-status',
    'PTA STATUS CHECK',
    'Phone lene se pehle, *PTA status* check',
    'Approved, tax due or blocked: know before you pay.',
    (j, t) async {
      await _checkApproved(j, t, demoImeis[0]);
      await _scrollTop(j, t);
    },
  ),
  Shot(
    '02-tax-calculator',
    'MOBILE TAX CALCULATOR',
    'Tax ka hisaab *second* mein',
    'Passport and CNIC rates, live dollar rate.',
    (j, t) async {
      await j.push(t, AppRoutes.calculator);
      await t.enterText(find.byKey(const Key('usdField')), '699');
      await j.settle(t, 16);
      FocusManager.instance.primaryFocus?.unfocus();
      await j.settle(t, 8);
    },
  ),
  Shot('03-scan', 'IMEI SCANNER', 'Dabba scan, *IMEI haazir*', 'Point at the box sticker. No typing.', (j, t) async {
    await j.tapText(t, 'Scan', frames: 8);
    if (find.text('Text').evaluate().isNotEmpty) await j.tapText(t, 'Text', frames: 4);
    j.scan.last!.emit(ImeiDetection(demoImeis[0], slot: 1));
    j.scan.last!.emit(ImeiDetection(demoImeis[1], slot: 2));
    await j.settle(t, 12);
  }),
  Shot('04-batch', 'FOR SHOPKEEPERS', 'Dukaandaron ke liye *batch scan*', 'Scan a stack of boxes, check them all.', (
    j,
    t,
  ) async {
    await j.tapText(t, 'Batch scan');
    await j.tapText(t, 'Scan karein', frames: 6);
    for (final imei in demoImeis) {
      j.scan.last!.emit(ImeiDetection(imei));
      await j.settle(t, 1);
    }
    await j.tapText(t, 'Done', frames: 8);
    await j.tapText(t, 'Sab check karein', frames: 40);
    await j.settle(t, 10);
  }),
  Shot('05-share-card', 'SHARE', 'WhatsApp pe *result card*', 'A clean card with a masked IMEI.', (j, t) async {
    await j.prefs.setShopName('Ali Mobiles');
    await _checkApproved(j, t, demoImeis[1]);
    await j.tapKey(t, 'shareButton', frames: 16);
  }),
  Shot(
    '06-reminders',
    'REMINDERS',
    'Namaz aur tips *reminders*',
    'Prayer times for your city, gentle tips.',
    (j, t) async {
      await j.prefs.setNotifNamaz(true);
      await j.push(t, AppRoutes.settings, frames: 12);
      for (final label in ['daily tips', 'NOTIFICATIONS', 'Notifications', 'Namaz']) {
        final f = find.text(label, skipOffstage: false).evaluate().isNotEmpty
            ? find.text(label, skipOffstage: false)
            : find.textContaining(label, skipOffstage: false);
        if (f.evaluate().isNotEmpty) {
          await _scrollTo(j, t, f, alignment: 0.12);
          return;
        }
      }
      throw const MissingFeature('reminders section in Settings');
    },
    fallback: Shot(
      '06-phones',
      'PHONE PRICES',
      'Har phone ki *qeemat aur tax*',
      'Popular models with passport and CNIC tax.',
      (j, t) async {
        await j.go(t, AppRoutes.phones, frames: 16);
      },
    ),
  ),
  Shot('07-news', 'MOBILE NEWS', 'Mobile news *ek jagah*', 'PTA, tax and launch headlines from trusted sources.', (
    j,
    t,
  ) async {
    await j.go(t, AppRoutes.news, frames: 24);
  }),
  Shot('08-privacy', 'PRIVATE BY DESIGN', 'Aap ka data sirf *aap ke phone* par', 'No account, no ads, no tracking.', (
    j,
    t,
  ) async {
    for (final imei in demoImeis.take(4)) {
      await j.go(t, AppRoutes.home);
      await _checkApproved(j, t, imei);
    }
    await j.go(t, AppRoutes.history, frames: 16);
  }),
];

// ---- composition ----------------------------------------------------------------

Future<ui.Image> _composeShot(Shot s, ui.Image app) async {
  final topLum = await stripLuminance(app, Rect.fromLTWH(0, 0, app.width.toDouble(), _statusBar * _dpr));
  final bottomLum = await stripLuminance(
    app,
    Rect.fromLTWH(0, app.height - _gestureBar * _dpr, app.width.toDouble(), _gestureBar * _dpr),
  );
  // Draw status bar + gesture handle onto the app image first.
  final screen = await paintToImage(app.width, app.height, (c, size) {
    c.drawImage(app, Offset.zero, Paint());
    statusBar(c, size.width, _statusBar, _dpr, dark: topLum < 0.45);
    gestureHandle(c, Offset.zero & size, _dpr, dark: bottomLum < 0.45);
  });
  return paintToImage(_canvasW, _canvasH, (c, size) {
    midnightBackground(c, size, glow: const Alignment(0.0, 0.35), glowAlpha: 0.16);
    dotGrid(c, Rect.fromLTWH(0, 0, size.width, 700), gap: 44, r: 2, color: const Color(0x10FFFFFF));
    const left = 110.0;
    pill(c, const Offset(left, 150), s.kicker, size: 30, padX: 26, padY: 12);
    final title = textPainter(
      '',
      spans: highlighted(s.title),
      size: 96,
      height: 1.06,
      tracking: -1.5,
      maxWidth: size.width - left * 2,
    );
    title.paint(c, const Offset(left, 236));
    final sub = textPainter(
      s.subtitle,
      size: 40,
      weight: FontWeight.w500,
      color: const Color(0xFFB9B9C0),
      height: 1.3,
      maxWidth: size.width - left * 2,
    );
    sub.paint(c, Offset(left, 236 + title.height + 26));
    final w = screen.width.toDouble(), h = screen.height.toDouble();
    final top = size.height - 80 - h;
    phoneFrame(
      c,
      Rect.fromLTWH((size.width - w) / 2, top, w, h),
      screen,
      radius: 76,
      bezel: 20,
      cameraY: _statusBar * _dpr / 2,
      // Play: "avoid device imagery". STORE_DEVICE_FRAME=1 draws a generic phone.
      device: Platform.environment['STORE_DEVICE_FRAME'] == '1',
    );
  });
}

// ---- tests ---------------------------------------------------------------------------

void main() {
  setUpAll(loadAllFonts);

  final only = Platform.environment['STORE_SHOT'];
  for (final s in shots) {
    if (only != null && !s.id.contains(only)) continue;
    testWidgets('screenshot ${s.id}', (t) async {
      await t.runAsync(loadAllFonts);
      final j = StoreJourney();
      await j.boot(t, sound: false, hapticsOn: false, prefsValues: {'theme_mode': 'light', 'notif_asked': true});
      t.view.physicalSize = _appLogical * _dpr;
      t.view.devicePixelRatio = _dpr;
      t.view.padding = const FakeViewPadding(top: _statusBar * _dpr, bottom: _gestureBar * _dpr);
      t.view.viewPadding = const FakeViewPadding(top: _statusBar * _dpr, bottom: _gestureBar * _dpr);
      await j.settle(t, 6);
      var shot = s;
      try {
        await s.drive(j, t);
      } on MissingFeature catch (e) {
        if (s.fallback == null) rethrow;
        // ignore: avoid_print
        print('${s.id}: $e not in the app yet; rendering ${s.fallback!.id} instead.');
        shot = s.fallback!;
        await shot.drive(j, t);
      }
      // Let entrance animations finish, then hold still for the capture.
      await j.settle(t, 14);
      final view = t.binding.renderViews.first;
      final app = (await t.runAsync(() => captureView(view)))!;
      final png = (await t.runAsync(() => _composeShot(shot, app)))!;
      // One file per slot: clear an older variant of this slot first.
      final dir = Directory('$_out/screenshots/phone')..createSync(recursive: true);
      for (final f in dir.listSync().whereType<File>()) {
        if (f.uri.pathSegments.last.startsWith(s.id.substring(0, 3))) f.deleteSync();
      }
      await t.runAsync(() => writePng('${dir.path}/${shot.id}.png', png));
      await t.runAsync(() => writePng('build/store_raw/${shot.id}.png', app));
      // Ignore cosmetic layout warnings from mid-animation frames.
      t.takeException();
    });
  }
}

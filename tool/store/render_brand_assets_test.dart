// Renders the Google Play brand assets with Billo's real painter and the app
// fonts: hi-res icon, adaptive-icon layers, themed (monochrome) icon and the
// feature graphic. Imports only the mascot, so it runs even while screens are
// being edited.
//
//   flutter test tool/store/render_brand_assets_test.dart
//
// (tool/store/build_store.sh runs this, the screenshots and the packaging.)
import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:approved_hai/app/mvvm/view/splash/splash_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'src/store_canvas.dart';

const _out = 'store/assets';

// ---- icon -----------------------------------------------------------------------

void _iconArt(
  Canvas c,
  Size s, {
  required bool background,
  required double face,
  required Offset badge,
  double badgeR = 118,
}) {
  if (background) _iconBackground(c, s);
  final centre = Offset(s.width / 2, s.height / 2 - s.height * 0.015);
  billoFace(c, centre, face * s.width / 1024);
  final k = s.width / 1024;
  tickBadge(c, centre + badge * k, badgeR * k, ring: 14 * k);
}

void _iconBackground(Canvas c, Size s) {
  midnightBackground(c, s, glow: const Alignment(0, -0.05), glowAlpha: 0.30);
  final k = s.width / 1024;
  final centre = Offset(s.width / 2, s.height / 2 - 15 * k);
  // A soft lime bloom behind the face (no hard ring): premium, not busy.
  c.drawCircle(
    centre,
    430 * k,
    Paint()
      ..shader = RadialGradient(
        colors: [
          Brand.lime.withValues(alpha: 0.22),
          Brand.lime.withValues(alpha: 0.07),
          Brand.lime.withValues(alpha: 0),
        ],
        stops: const [0, 0.55, 1],
      ).createShader(Rect.fromCircle(center: centre, radius: 430 * k)),
  );
  // Top-left sheen, like light on glass.
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: const Alignment(0.2, 0.1),
        colors: [Colors.white.withValues(alpha: 0.07), Colors.white.withValues(alpha: 0)],
      ).createShader(r),
  );
}

// ---- feature graphic ----------------------------------------------------------------

/// Lime ground (Play: avoid white/black/dark-grey feature graphics, they blend
/// into the store), midnight type, Billo on a midnight disc. Everything key
/// sits inside the centre 90 % so nothing is lost to cropping.
void _featureGraphic(Canvas c, Size s) {
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Brand.limeLight, Brand.lime, Brand.limeDeep],
        stops: [0, 0.5, 1],
      ).createShader(r),
  );
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-0.6, -0.8),
        radius: 1.0,
        colors: [Colors.white.withValues(alpha: 0.35), Colors.white.withValues(alpha: 0)],
      ).createShader(r),
  );
  dotGrid(
    c,
    Rect.fromLTWH(s.width * 0.52, 0, s.width * 0.48, s.height),
    gap: 26,
    r: 1.5,
    color: const Color(0x1A111114),
  );
  const left = 84.0;
  pill(
    c,
    const Offset(left, 92),
    'PTA  ·  IMEI  ·  TAX',
    size: 17,
    padX: 16,
    padY: 8,
    tracking: 1.6,
    fill: Brand.midnight,
    ink: Brand.lime,
  );
  final word = textPainter('Approved Hai?', size: 74, tracking: -2, height: 1, color: Brand.midnight);
  word.paint(c, const Offset(left - 3, 148));
  textPainter(
    'Phone lene se pehle, check karein.',
    size: 27,
    weight: FontWeight.w600,
    color: const Color(0xCC111114),
    height: 1.2,
  ).paint(c, Offset(left, 148 + word.height + 18));
  var x = left;
  for (final chip in ['PTA status', 'Tax calculator', 'IMEI scan']) {
    x +=
        pill(
          c,
          Offset(x, 330),
          chip,
          size: 19,
          fill: Brand.midnight,
          ink: Colors.white,
          weight: FontWeight.w700,
          tracking: 0,
          padX: 18,
          padY: 11,
        ) +
        12;
  }
  // Billo on a midnight disc, with an "approved" tag.
  final disc = Offset(s.width * 0.785, s.height * 0.5);
  c.drawCircle(
    disc.translate(0, 18),
    168,
    Paint()
      ..color = const Color(0x55394A00)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
  );
  final discRect = Rect.fromCircle(center: disc, radius: 168);
  c.drawCircle(
    disc,
    168,
    Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.5),
        radius: 1.0,
        colors: [Brand.card, Brand.midnight, Brand.midnightDeep],
        stops: [0, 0.6, 1],
      ).createShader(discRect),
  );
  c.drawCircle(
    disc,
    150,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = Brand.lime.withValues(alpha: 0.5),
  );
  billoFull(c, Rect.fromCenter(center: disc.translate(0, 6), width: 290, height: 310), mood: BilloMood.happy);
  c.save();
  final tag = Offset(disc.dx - 262, disc.dy + 74);
  c.translate(tag.dx, tag.dy);
  c.rotate(-0.07);
  const rect = Rect.fromLTWH(0, 0, 196, 64);
  c.drawRRect(
    RRect.fromRectAndRadius(rect.shift(const Offset(0, 10)), const Radius.circular(20)),
    Paint()
      ..color = const Color(0x66000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
  );
  c.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(20)), Paint()..color = Colors.white);
  tickBadge(c, const Offset(34, 32), 20);
  textPainter('APPROVED', size: 21, color: Brand.midnight, tracking: 1.4, height: 1).paint(c, const Offset(64, 21));
  c.restore();
}

// ---- tests ---------------------------------------------------------------------------

void main() {
  setUpAll(loadAllFonts);

  testWidgets('icon', (tester) async {
    await tester.runAsync(() async {
      await loadAllFonts();
      // Play hi-res icon + iOS / legacy source: full bleed, no transparency.
      final full = await paintToImage(
        1024,
        1024,
        (c, s) => _iconArt(c, s, background: true, face: 640, badge: const Offset(210, 215)),
      );
      await writePng('$_out/icon/icon-1024.png', full);
      await writePng(
        '$_out/icon-512.png',
        await paintToImage(512, 512, (c, s) {
          c.drawImageRect(
            full,
            const Rect.fromLTWH(0, 0, 1024, 1024),
            Offset.zero & s,
            Paint()..filterQuality = FilterQuality.high,
          );
        }),
      );
      // Android adaptive layers (108 dp canvas, 66 dp safe circle = r 313 px).
      await paintPng(
        '$_out/icon/adaptive-foreground.png',
        1024,
        1024,
        (c, s) => _iconArt(c, s, background: false, face: 470, badge: const Offset(150, 150), badgeR: 88),
      );
      await paintPng('$_out/icon/adaptive-background.png', 1024, 1024, _iconBackground);
      // Android 13 themed icon: a single-colour silhouette, tinted by the system.
      await paintPng(
        '$_out/icon/adaptive-monochrome.png',
        1024,
        1024,
        (c, s) => magnifierMark(c, s, color: Colors.white, scale: 0.78),
      );
      // Preview of the adaptive icon as a launcher shows it: the centre 72 of
      // 108 dp under a circle mask.
      await paintPng('$_out/icon/preview-adaptive-circle.png', 512, 512, (c, s) {
        c.clipPath(Path()..addOval(Offset.zero & s));
        const k = 512 / (1024 * 72 / 108);
        c.scale(k);
        c.translate(-1024 * 18 / 108, -1024 * 18 / 108);
        _iconBackground(c, const Size(1024, 1024));
        _iconArt(c, const Size(1024, 1024), background: false, face: 470, badge: const Offset(150, 150), badgeR: 88);
      });
    });
  });

  testWidgets('native splash marks', (tester) async {
    await tester.runAsync(() async {
      // Legacy / iOS launch image: the 192 dp mark at 4x.
      await paintPng('assets/brand/splash_mark.png', 768, 768, SplashMark.paintMark);
      // Android 12+: a 288 dp icon box at 4x, shown through a 192 dp circle,
      // so the same 768 px mark sits in the middle of 1152 px.
      await paintPng('assets/brand/splash_mark_android12.png', 1152, 1152, (c, s) {
        c.translate(192, 192);
        SplashMark.paintMark(c, const Size.square(768));
      });
    });
  });

  testWidgets('feature graphic', (tester) async {
    await tester.runAsync(() async {
      await loadAllFonts();
      await paintPng('$_out/feature-graphic.png', 1024, 500, _featureGraphic);
    });
  });
}

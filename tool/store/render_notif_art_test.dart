// Renders the big-picture notification art (1024 × 512, 2:1) with Billo's real
// painter and the app fonts, into both places the app reads it from:
//   assets/data/notif_big_<name>.png                       (iOS attachment)
//   android/app/src/main/res/drawable-nodpi/notif_big_<name>.png
//
//   flutter test tool/store/render_notif_art_test.dart
//
// Android crops a big picture to roughly 2:1 and shows it under the text, so
// every key element stays inside the middle 90 % and the left text block is
// short. Namaz and Jumu'ah art is calm and has no mascot.
import 'dart:math' as math;

import 'package:approved_hai/app/mvvm/model/pta_status.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'src/store_canvas.dart';

const _w = 1024;
const _h = 512;

Future<void> _write(String name, void Function(Canvas c, Size s) paint) async {
  final image = await paintToImage(_w, _h, paint);
  await writePng('assets/data/notif_big_$name.png', image);
  await writePng('android/app/src/main/res/drawable-nodpi/notif_big_$name.png', image);
}

/// Headline (second line lime), then a lime pill.
void _copy(Canvas c, String line1, String line2, String pillText, {double top = 120}) {
  const left = 64.0;
  final a = textPainter(line1, size: 58, tracking: -1.2, height: 1.05);
  a.paint(c, Offset(left, top));
  final b = textPainter(line2, size: 58, tracking: -1.2, height: 1.05, color: Brand.lime);
  b.paint(c, Offset(left, top + a.height));
  final pillTop = top + a.height + b.height + 28;
  c.drawRRect(
    RRect.fromRectAndRadius(Rect.fromLTWH(left, pillTop + 6, 10, 10), const Radius.circular(5)),
    Paint()..color = Colors.transparent,
  );
  final t = textPainter(pillText, size: 24, color: Brand.midnight, tracking: 0.4, height: 1);
  final r = RRect.fromRectAndRadius(
    Rect.fromLTWH(left, pillTop, t.width + 44, t.height + 30),
    const Radius.circular(40),
  );
  c.drawRRect(
    r.shift(const Offset(0, 6)),
    Paint()
      ..color = Brand.lime.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14),
  );
  c.drawRRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Brand.limeLight, Brand.lime],
      ).createShader(r.outerRect),
  );
  t.paint(c, Offset(left + 22, pillTop + 15));
}

void _sparkle(Canvas c, Offset o, double r, Color color) {
  c.drawPath(
    Path()
      ..moveTo(o.dx, o.dy - r)
      ..quadraticBezierTo(o.dx + r * 0.12, o.dy - r * 0.12, o.dx + r, o.dy)
      ..quadraticBezierTo(o.dx + r * 0.12, o.dy + r * 0.12, o.dx, o.dy + r)
      ..quadraticBezierTo(o.dx - r * 0.12, o.dy + r * 0.12, o.dx - r, o.dy)
      ..quadraticBezierTo(o.dx - r * 0.12, o.dy - r * 0.12, o.dx, o.dy - r)
      ..close(),
    Paint()..color = color,
  );
}

// ---- scam alert ----------------------------------------------------------------

void _alert(Canvas c, Size s) {
  midnightBackground(c, s, glow: const Alignment(0.55, 0.1), glowAlpha: 0.16);
  // Warm danger bloom behind the sign.
  const centre = Offset(600, 250);
  c.drawCircle(
    centre,
    210,
    Paint()
      ..shader = RadialGradient(colors: [const Color(0xFFF59E0B).withValues(alpha: 0.30), const Color(0x00F59E0B)])
          .createShader(Rect.fromCircle(center: centre, radius: 210)),
  );
  // Rounded warning triangle.
  final tri = Path()
    ..moveTo(600, 128)
    ..lineTo(712, 338)
    ..lineTo(488, 338)
    ..close();
  final round = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 34
    ..strokeJoin = StrokeJoin.round;
  c.drawPath(
    tri.shift(const Offset(0, 14)),
    Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
  );
  final grad = const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFFD166), Color(0xFFF59E0B), Color(0xFFD97706)],
  ).createShader(const Rect.fromLTWH(488, 110, 224, 246));
  c.drawPath(tri, round..shader = grad);
  c.drawPath(tri, Paint()..shader = grad);
  final ink = Paint()
    ..color = Brand.midnight
    ..strokeWidth = 22
    ..strokeCap = StrokeCap.round;
  c.drawLine(const Offset(600, 200), const Offset(600, 270), ink);
  c.drawCircle(const Offset(600, 312), 13, Paint()..color = Brand.midnight);
  billoFull(c, const Rect.fromLTWH(740, 120, 250, 268), mood: BilloMood.shocked);
  _sparkle(c, const Offset(744, 120), 14, const Color(0xFFFFD166));
  _copy(c, 'Scam alert!', 'Pehle IMEI.', 'OLX · USED PHONE');
}

// ---- news ------------------------------------------------------------------------

void _news(Canvas c, Size s) {
  midnightBackground(c, s, glow: const Alignment(0.4, -0.1), glowAlpha: 0.20);
  dotGrid(c, Rect.fromLTWH(460, 0, 564, s.height), gap: 30, r: 1.5, color: const Color(0x12FFFFFF));
  // A fanned stack of headline cards.
  void card(double angle, Offset at, {required bool top}) {
    c.save();
    c.translate(at.dx, at.dy);
    c.rotate(angle);
    const r = Rect.fromLTWH(-120, -80, 240, 160);
    c.drawRRect(
      RRect.fromRectAndRadius(r.shift(const Offset(0, 12)), const Radius.circular(22)),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(r, const Radius.circular(22)),
      Paint()..color = top ? Colors.white : Brand.card,
    );
    final line = Paint()..color = top ? const Color(0xFFDADADF) : const Color(0x33FFFFFF);
    c.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(-96, -56, 76, 64), const Radius.circular(12)),
      Paint()..color = top ? Brand.lime : const Color(0x22FFFFFF),
    );
    for (var i = 0; i < 3; i++) {
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-8, -52 + i * 22.0, i == 2 ? 72 : 104, 12), const Radius.circular(6)),
        line,
      );
    }
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-96, 26, 192, 12), const Radius.circular(6)), line);
    c.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-96, 48, 140, 12), const Radius.circular(6)), line);
    if (top) {
      textPainter('PTA', size: 22, color: Brand.midnight, height: 1).paint(c, const Offset(-82, -36));
    }
    c.restore();
  }

  card(-0.16, const Offset(600, 280), top: false);
  card(0.05, const Offset(628, 250), top: true);
  billoFull(c, const Rect.fromLTWH(770, 130, 230, 248), mood: BilloMood.happy);
  _sparkle(c, const Offset(760, 150), 12, Brand.lime);
  _sparkle(c, const Offset(990, 120), 8, Brand.limeLight);
  _copy(c, 'Taaza khabar,', 'ek jagah.', 'PTA · TAX · LAUNCH');
}

// ---- namaz / jumu'ah (calm, no mascot) -------------------------------------------------

void _night(Canvas c, Size s) {
  final r = Offset.zero & s;
  c.drawRect(
    r,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF0D1A16), Color(0xFF0E1412), Brand.midnightDeep],
      ).createShader(r),
  );
  c.drawRect(
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.45, -0.4),
        radius: 0.8,
        colors: [Brand.lime.withValues(alpha: 0.16), Brand.lime.withValues(alpha: 0)],
      ).createShader(r),
  );
  // Stars.
  final rnd = math.Random(7);
  for (var i = 0; i < 60; i++) {
    final o = Offset(440 + rnd.nextDouble() * 580, 20 + rnd.nextDouble() * 260);
    c.drawCircle(
      o,
      0.8 + rnd.nextDouble() * 1.6,
      Paint()..color = Colors.white.withValues(alpha: 0.2 + rnd.nextDouble() * 0.5),
    );
  }
}

void _crescent(Canvas c, Offset centre, double r) {
  c.drawCircle(
    centre,
    r * 1.9,
    Paint()
      ..shader = RadialGradient(colors: [Brand.lime.withValues(alpha: 0.25), Brand.lime.withValues(alpha: 0)])
          .createShader(Rect.fromCircle(center: centre, radius: r * 1.9)),
  );
  final moon = Path.combine(
    PathOperation.difference,
    Path()..addOval(Rect.fromCircle(center: centre, radius: r)),
    Path()..addOval(Rect.fromCircle(center: centre.translate(r * 0.42, -r * 0.22), radius: r * 0.86)),
  );
  c.drawPath(
    moon,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Brand.limeLight, Brand.lime, Brand.limeDeep],
      ).createShader(Rect.fromCircle(center: centre, radius: r)),
  );
}

/// A mosque skyline: central dome, two side domes, two minarets.
void _mosque(Canvas c, Rect area) {
  final b = area.bottom;
  final cx = area.center.dx;
  final p = Path();
  // Base.
  p.addRect(Rect.fromLTRB(area.left + 40, b - 90, area.right - 40, b));
  // Central dome with finial.
  p.addOval(Rect.fromCenter(center: Offset(cx, b - 120), width: 170, height: 150));
  p.addRect(Rect.fromLTRB(cx - 85, b - 120, cx + 85, b - 90));
  p.addRect(Rect.fromLTRB(cx - 3, b - 222, cx + 3, b - 190));
  p.addOval(Rect.fromCircle(center: Offset(cx, b - 226), radius: 7));
  // Side domes.
  for (final dx in [-130.0, 130.0]) {
    p.addOval(Rect.fromCenter(center: Offset(cx + dx, b - 96), width: 84, height: 72));
  }
  // Minarets.
  for (final dx in [-215.0, 215.0]) {
    p.addRect(Rect.fromLTRB(cx + dx - 13, b - 250, cx + dx + 13, b));
    p.addRect(Rect.fromLTRB(cx + dx - 20, b - 190, cx + dx + 20, b - 178));
    p.moveTo(cx + dx - 15, b - 250);
    p.lineTo(cx + dx, b - 292);
    p.lineTo(cx + dx + 15, b - 250);
    p.close();
  }
  c.drawPath(
    p,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [const Color(0xFF26332B), const Color(0xFF121815).withValues(alpha: 1)],
      ).createShader(area),
  );
  // Lit arched doorway and windows.
  final glow = Paint()..color = Brand.lime.withValues(alpha: 0.8);
  final door = Path()
    ..moveTo(cx - 22, b)
    ..lineTo(cx - 22, b - 44)
    ..arcToPoint(Offset(cx + 22, b - 44), radius: const Radius.circular(22))
    ..lineTo(cx + 22, b)
    ..close();
  c.drawPath(
    door,
    Paint()
      ..color = Brand.lime.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
  );
  c.drawPath(door, glow);
  for (final dx in [-80.0, -50.0, 50.0, 80.0]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + dx, b - 50), width: 12, height: 24),
        const Radius.circular(6),
      ),
      Paint()..color = Brand.lime.withValues(alpha: 0.55),
    );
  }
}

void _namaz(Canvas c, Size s) {
  _night(c, s);
  _crescent(c, const Offset(880, 112), 54);
  _mosque(c, const Rect.fromLTWH(470, 150, 520, 362));
  _copy(c, 'Namaz ka waqt', 'ho gaya.', 'PEHLE NAMAZ, PHIR KAAM');
}

void _jumma(Canvas c, Size s) {
  _night(c, s);
  _crescent(c, const Offset(880, 112), 54);
  _mosque(c, const Rect.fromLTWH(470, 150, 520, 362));
  // Hanging lanterns.
  for (final (x, len) in [(520.0, 90.0), (585.0, 140.0)]) {
    c.drawLine(
      Offset(x, 0),
      Offset(x, len),
      Paint()
        ..color = Brand.lime.withValues(alpha: 0.5)
        ..strokeWidth = 2,
    );
    final body = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(x, len + 22), width: 26, height: 40),
      const Radius.circular(10),
    );
    c.drawRRect(
      body,
      Paint()
        ..color = Brand.lime.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    c.drawRRect(body, Paint()..color = Brand.limeLight);
  }
  _copy(c, 'Jumma', 'Mubarak', 'DUA MEIN YAAD RAKHEIN');
}

void main() {
  setUpAll(loadAllFonts);

  testWidgets('notification art', (tester) async {
    await tester.runAsync(() async {
      await loadAllFonts();
      await _write('alert', _alert);
      await _write('news', _news);
      await _write('namaz', _namaz);
      await _write('jumma', _jumma);
    });
  });
}

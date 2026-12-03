import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'billo_pose.dart';

/// Paints Billo from layered, gradient-shaded vector parts — the approved
/// clay-style concept (`docs/brand/screens-concept.html`, `<symbol id="billo">`,
/// a 300 × 320 art board) — posed by a [BilloPose].
///
/// [headOnly] paints just the face (ears, head, patch, eyes, nose, mouth),
/// fitted to the canvas: used for the app icon.
class BilloPainter extends CustomPainter {
  const BilloPainter(this.pose, {this.headOnly = false});

  final BilloPose pose;
  final bool headOnly;

  static const Rect _board = Rect.fromLTWH(0, 0, 300, 320);
  static const Rect _face = Rect.fromLTRB(56, 26, 244, 214);

  // Palette from the concept art, recoloured for Midnight + lime: a midnight
  // collar with a lime stitch, a lime lens ring, lime-green eyes.
  static const _ink = Color(0xFF111114);
  static const _pink = Color(0xFFFF8FB1);
  static const _earPink = Color(0xFFFFB3C7);
  static const _line = Color(0xFF6B6B74);
  static const _whisker = Color(0xFF8E8E98);
  static const _foot = Color(0xFFEBEBEF);
  static const _headStops = [Color(0xFFFFFFFF), Color(0xFFEBEBEF), Color(0xFFBCBCC5)];
  static const _patchStops = [Color(0xFFFFC27A), Color(0xFFE0812F)];
  static const _eyeStops = [Color(0xFFE2FF6E), Color(0xFF6E9A0C)];
  static const _bellStops = [Color(0xFFFFF1B0), Color(0xFFE0A100)];
  static const _collarStops = [Color(0xFF34343C), Color(0xFF0B0B0E)];
  static const _glassStops = [Color(0xF2FFFFFF), Color(0x8CE4F5B0)];

  @override
  void paint(Canvas canvas, Size size) {
    final view = headOnly ? _face : _board;
    final s = math.min(size.width / view.width, size.height / view.height);
    canvas.save();
    canvas.translate((size.width - view.width * s) / 2, (size.height - view.height * s) / 2);
    canvas.scale(s);
    canvas.translate(-view.left, -view.top);
    if (headOnly) {
      _paintFace(canvas);
    } else {
      _paintFull(canvas);
    }
    canvas.restore();
  }

  // ---------------------------------------------------------------- shading helpers

  /// A radial gradient laid out like SVG `objectBoundingBox` units, so the
  /// shading matches the concept art on non-square parts.
  static Paint _radial(
    Rect box,
    List<Color> colors, {
    double cx = 0.4,
    double cy = 0.3,
    double r = 0.8,
    List<double>? stops,
  }) => Paint()
    ..shader = RadialGradient(
      center: Alignment(cx * 2 - 1, cy * 2 - 1),
      radius: r,
      colors: colors,
      stops: stops ?? (colors.length == 3 ? const [0, 0.6, 1] : null),
      transform: _BoxTransform(box),
    ).createShader(const Rect.fromLTWH(0, 0, 1, 1));

  static Paint _head(Rect box) => _radial(box, _headStops);
  static Paint _patch(Rect box) => _radial(box, _patchStops);

  static Rect _oval(double cx, double cy, double rx, double ry) =>
      Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);

  static void _rotateAbout(Canvas c, Offset p, double a) {
    c
      ..translate(p.dx, p.dy)
      ..rotate(a)
      ..translate(-p.dx, -p.dy);
  }

  static void _scaleAbout(Canvas c, Offset p, double sx, double sy) {
    c
      ..translate(p.dx, p.dy)
      ..scale(sx, sy)
      ..translate(-p.dx, -p.dy);
  }

  // ---------------------------------------------------------------- full figure

  void _paintFull(Canvas canvas) {
    final p = pose;
    // Ground shadow stays on the floor and shrinks while Billo is in the air.
    final lift = (p.hop / 60).clamp(0.0, 0.5);
    final shadowRect = _oval(150, 298, 96 * (1 - lift), 13 * (1 - lift));
    canvas.drawOval(
      shadowRect,
      _radial(shadowRect, [const Color(0x47111114), const Color(0x00111114)], cx: 0.5, cy: 0.5, r: 0.5),
    );

    canvas.save();
    canvas.translate(p.tremble, -p.hop);
    _scaleAbout(canvas, const Offset(150, 296), p.breathe * (1 + 0.06 * p.squash), p.breathe * (1 - 0.07 * p.squash));
    _scaleAbout(canvas, const Offset(150, 190), p.puff, p.puff);

    _paintTail(canvas);
    _paintBody(canvas);
    _paintFace(canvas);
    _paintCollar(canvas);
    _paintLens(canvas);
    _paintSweat(canvas);
    canvas.restore();

    _paintSparkles(canvas);
    _paintZz(canvas);
  }

  void _paintTail(Canvas canvas) {
    final tail = Path()
      ..moveTo(214, 260)
      ..cubicTo(262, 250, 272, 200, 246, 186)
      ..cubicTo(240, 206, 236, 226, 206, 236)
      ..close();
    canvas.save();
    _rotateAbout(canvas, const Offset(212, 248), pose.tail);
    canvas.drawPath(tail, _patch(tail.getBounds()));
    canvas.restore();
  }

  void _paintBody(Canvas canvas) {
    final body = _oval(150, 236, 74, 62);
    canvas.drawOval(body, _head(body));
    // Feet with a little underside shading.
    for (final x in [124.0, 176.0]) {
      final foot = _oval(x, 290, 22, 12);
      canvas.drawOval(foot, _radial(foot, const [Color(0xFFF7F7F9), _foot, Color(0xFFCBCBD2)], cy: 0.25));
    }
    // Soft contact shadow where the head sits on the body (clay depth).
    canvas.drawOval(
      _oval(150, 204, 66, 13),
      Paint()
        ..color = const Color(0x52888890)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
  }

  void _paintFace(Canvas canvas) {
    _paintEars(canvas);
    if (pose.puff > 1.001) _paintTufts(canvas, ((pose.puff - 1) / 0.08).clamp(0.0, 1.0));
    final head = _oval(150, 134, 90, 76);
    canvas.drawOval(head, _head(head));

    final patch = Path()
      ..moveTo(70, 120)
      ..cubicTo(74, 80, 110, 62, 146, 64)
      ..cubicTo(130, 84, 124, 110, 104, 128)
      ..cubicTo(92, 138, 76, 136, 70, 120)
      ..close();
    canvas.drawPath(patch, _patch(patch.getBounds()));

    // Cheeks, softly blurred like blush on clay.
    final blush = Paint()
      ..color = _pink.withValues(alpha: 0.45)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    canvas.drawOval(_oval(92, 150, 12, 8), blush);
    canvas.drawOval(_oval(208, 150, 12, 8), blush);

    _paintBrows(canvas);
    _paintEye(canvas, const Offset(114, 130));
    _paintEye(canvas, const Offset(186, 130));
    _paintMouth(canvas);

    final nose = Path()
      ..moveTo(144, 156)
      ..quadraticBezierTo(143, 155.5, 144.5, 155.5)
      ..lineTo(155.5, 155.5)
      ..quadraticBezierTo(157, 155.5, 156, 157)
      ..lineTo(151.2, 163)
      ..quadraticBezierTo(150, 164.3, 148.8, 163)
      ..close();
    canvas.drawPath(nose, _radial(nose.getBounds(), const [Color(0xFFFFB8CD), _pink], cy: 0.2));

    final whisker = Paint()
      ..color = _whisker
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(96, 160), const Offset(60, 154), whisker)
      ..drawLine(const Offset(96, 168), const Offset(62, 174), whisker)
      ..drawLine(const Offset(204, 160), const Offset(240, 154), whisker)
      ..drawLine(const Offset(204, 168), const Offset(238, 174), whisker);

    // Head shine.
    canvas.save();
    _rotateAbout(canvas, const Offset(176, 84), 12 * math.pi / 180);
    canvas.drawOval(
      _oval(176, 84, 18, 9),
      Paint()
        ..color = const Color(0xB3FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    canvas.restore();
  }

  void _paintEars(Canvas canvas) {
    final d = pose.earDroop;
    // Left ear wears the orange patch.
    canvas.save();
    canvas.translate(0, 6 * d);
    _rotateAbout(canvas, const Offset(104, 100), -0.5 * d);
    final left = Path()
      ..moveTo(72, 112)
      ..lineTo(84, 36)
      ..lineTo(136, 82)
      ..close();
    canvas.drawPath(left, _patch(left.getBounds()));
    canvas.drawPath(
      Path()
        ..moveTo(86, 96)
        ..lineTo(92, 56)
        ..lineTo(120, 82)
        ..close(),
      _radial(const Rect.fromLTRB(86, 56, 120, 96), const [Color(0xFFFFCAD8), _earPink, Color(0xFFF08FAB)]),
    );
    canvas.restore();

    canvas.save();
    canvas.translate(0, 6 * d);
    _rotateAbout(canvas, const Offset(196, 100), 0.5 * d);
    final right = Path()
      ..moveTo(228, 112)
      ..lineTo(216, 36)
      ..lineTo(164, 82)
      ..close();
    canvas.drawPath(right, _head(right.getBounds()));
    canvas.drawPath(
      Path()
        ..moveTo(214, 96)
        ..lineTo(208, 56)
        ..lineTo(180, 82)
        ..close(),
      _radial(const Rect.fromLTRB(180, 56, 214, 96), const [Color(0xFFFFCAD8), _earPink, Color(0xFFF08FAB)]),
    );
    canvas.restore();
  }

  /// Fur standing on end (shocked).
  void _paintTufts(Canvas canvas, double k) {
    final paint = Paint()..color = const Color(0xFFDFDFE5);
    for (final deg in [-160.0, -128.0, -98.0, -70.0, -40.0, -8.0, 172.0]) {
      final a = deg * math.pi / 180;
      Offset at(double da, double grow) =>
          Offset(150 + (90 + grow) * math.cos(a + da), 134 + (76 + grow) * math.sin(a + da));
      canvas.drawPath(
        Path()
          ..moveTo(at(-0.09, -6).dx, at(-0.09, -6).dy)
          ..lineTo(at(0, 12 * k).dx, at(0, 12 * k).dy)
          ..lineTo(at(0.09, -6).dx, at(0.09, -6).dy)
          ..close(),
        paint,
      );
    }
  }

  void _paintBrows(Canvas canvas) {
    final worry = pose.browWorry.clamp(0.0, 1.0);
    final raise = pose.browRaise;
    final alpha = math.max(worry, raise.clamp(0.0, 1.0));
    if (alpha < 0.01) return;
    void brow(Offset outer, Offset inner, Color color) {
      final lift = raise * 5;
      final o = outer.translate(0, -lift + worry * 4);
      final i = inner.translate(0, -lift - worry * 6);
      final mid = Offset((o.dx + i.dx) / 2, math.min(o.dy, i.dy) - 4 - raise * 2);
      canvas.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, i.dx, i.dy),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: alpha),
      );
    }

    brow(const Offset(98, 102), const Offset(126, 102), const Color(0xFF9A4A12));
    brow(const Offset(202, 102), const Offset(174, 102), _line);
  }

  void _paintEye(Canvas canvas, Offset c) {
    final p = pose;
    final happy = p.happyEyes.clamp(0.0, 1.0);
    final lid = p.lid.clamp(0.0, 1.0);
    final openAlpha = (1 - happy) * (lid > 0.94 ? 0 : 1);
    if (openAlpha > 0.01) {
      final layered = openAlpha < 0.99;
      if (layered) canvas.saveLayer(_oval(c.dx, c.dy, 24, 26), Paint()..color = Color.fromRGBO(0, 0, 0, openAlpha));
      canvas.save();
      _scaleAbout(canvas, c, 1, math.max(0.06, 1 - lid));
      final eye = _oval(c.dx, c.dy, 20, 22);
      canvas.drawOval(eye, _radial(eye, _eyeStops, cy: 0.35, r: 0.7));
      canvas.save();
      canvas.clipPath(Path()..addOval(eye));
      final ps = p.pupilScale;
      final pupil = Offset(c.dx + p.lookX * 7, c.dy + 2 + p.lookY * 5);
      canvas.drawOval(_oval(pupil.dx, pupil.dy, 7 * (0.35 + 0.65 * ps) * 1.05, 15 * ps), Paint()..color = _ink);
      // Upper-lid shade for a rounded, sunk-in eyeball.
      canvas.drawRect(
        eye,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x40111114), Color(0x00111114)],
            stops: [0, 0.4],
          ).createShader(eye),
      );
      canvas.restore();
      final hl = Offset(c.dx + 6 + p.lookX * 2, c.dy - 8);
      canvas.drawCircle(hl, 5 * (0.7 + 0.3 * ps), Paint()..color = Colors.white);
      canvas.drawCircle(Offset(c.dx - 5, c.dy + 9), 2, Paint()..color = const Color(0xB3FFFFFF));
      canvas.restore();
      if (layered) canvas.restore();
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..color = _ink;
    // Closed lids (blink / sleepy): a soft downward curve.
    final closed = (1 - happy) * ((lid - 0.72) / 0.22).clamp(0.0, 1.0);
    if (closed > 0.01) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - 15, c.dy + 2)
          ..quadraticBezierTo(c.dx, c.dy + 12, c.dx + 15, c.dy + 2),
        line
          ..strokeWidth = 4
          ..color = _ink.withValues(alpha: closed),
      );
    }
    // Happy: upturned arcs.
    if (happy > 0.01) {
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - 15, c.dy + 6)
          ..quadraticBezierTo(c.dx, c.dy - 14, c.dx + 15, c.dy + 6),
        line
          ..strokeWidth = 5
          ..color = _ink.withValues(alpha: happy),
      );
    }
  }

  void _paintMouth(Canvas canvas) {
    final p = pose;
    final open = p.mouthOpen.clamp(0.0, 1.0);
    if (open > 0.01) {
      final depth = 168 + 20 * open;
      final mouth = Path()
        ..moveTo(137, 168)
        ..quadraticBezierTo(150, depth + 6, 163, 168)
        ..quadraticBezierTo(150, 171, 137, 168)
        ..close();
      canvas.drawPath(mouth, Paint()..color = const Color(0xFF7E2643));
      canvas.save();
      canvas.clipPath(mouth);
      canvas.drawOval(_oval(150, depth + 2, 9, 7 * open), Paint()..color = _pink);
      canvas.restore();
    }
    final o = p.mouthO.clamp(0.0, 1.0);
    if (o > 0.01) {
      final m = _oval(150, 178, 6.5 * o, 8.5 * o);
      canvas.drawOval(m, _radial(m, const [Color(0xFF9A3456), Color(0xFF5A1D33)], cy: 0.7));
    }
    final lineAlpha = 1 - o;
    if (lineAlpha < 0.01) return;
    final f = p.mouthFrown.clamp(0.0, 1.0);
    Offset l(Offset a, Offset b) => Offset.lerp(a, b, f)!;
    final start = l(const Offset(150, 164), const Offset(150, 168));
    final path = Path();
    for (final dir in [-1.0, 1.0]) {
      final ctrl = l(Offset(150 + 8 * dir, 176), Offset(150 + 8 * dir, 164));
      final end = l(Offset(150 + 18 * dir, 170), Offset(150 + 16 * dir, 175));
      path
        ..moveTo(start.dx, start.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = _line.withValues(alpha: lineAlpha),
    );
  }

  void _paintCollar(Canvas canvas) {
    final collar = Path()
      ..moveTo(90, 196)
      ..cubicTo(120, 212, 180, 212, 210, 196)
      ..cubicTo(212, 204, 210, 210, 206, 214)
      ..cubicTo(176, 226, 124, 226, 94, 214)
      ..cubicTo(90, 210, 88, 204, 90, 196)
      ..close();
    final box = collar.getBounds();
    canvas.drawPath(
      collar,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _collarStops,
        ).createShader(box),
    );
    // Collar sheen.
    canvas.drawPath(
      Path()
        ..moveTo(100, 203)
        ..cubicTo(126, 214, 174, 214, 200, 203),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x8CD4FF3A),
    );
    final bell = _oval(150, 226, 14, 14);
    canvas.drawCircle(
      const Offset(150, 228.5),
      14,
      Paint()
        ..color = const Color(0x33000000)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
    );
    canvas.drawOval(bell, _radial(bell, _bellStops, cx: 0.35));
    canvas.drawPath(
      Path()
        ..moveTo(144, 226)
        ..relativeLineTo(4.5, 4.5)
        ..relativeLineTo(7.5, -8.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF7A5200),
    );
  }

  void _paintLens(Canvas canvas) {
    final p = pose;
    canvas.save();
    canvas.translate(p.lensX, p.lensY);
    _rotateAbout(canvas, const Offset(196, 218), p.lensTilt);

    // Handle.
    canvas.save();
    _rotateAbout(canvas, const Offset(232, 249), -30 * math.pi / 180);
    final handle = const Rect.fromLTWH(226, 222, 12, 54);
    canvas.drawRRect(
      RRect.fromRectAndRadius(handle, const Radius.circular(6)),
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3C3C45), _ink, Color(0xFF050506)],
          stops: [0, 0.55, 1],
        ).createShader(handle),
    );
    canvas.restore();

    // Ring and glass.
    final ring = _oval(214, 200, 34, 34);
    canvas.drawOval(ring, _radial(ring, const [Color(0xFFEBFF9A), Color(0xFFD4FF3A), Color(0xFF94BC10)], cx: 0.35));
    final glass = _oval(214, 200, 26, 26);
    canvas.drawOval(glass, _radial(glass, _glassStops, cx: 0.35));
    canvas.drawPath(
      Path()
        ..moveTo(200, 196)
        ..arcToPoint(const Offset(214, 182), radius: const Radius.circular(16)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xE6FFFFFF),
    );
    if (p.glint >= 0 && p.glint <= 1) {
      canvas.save();
      canvas.clipPath(Path()..addOval(glass));
      final d = -44 + 88 * p.glint;
      final at = Offset(214 + d * 0.707, 200 + d * 0.707);
      _rotateAbout(canvas, at, -math.pi / 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: at, width: 72, height: 11), const Radius.circular(6)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85 * math.sin(math.pi * p.glint))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.restore();
    }

    // The paw holding it.
    final paw = _oval(190, 222, 16, 12);
    canvas.drawOval(paw, _radial(paw, const [Color(0xFFFFFFFF), Color(0xFFF5F5F8), Color(0xFFCFCFD6)], cy: 0.25));
    canvas.restore();
  }

  void _paintSweat(Canvas canvas) {
    final a = pose.sweat.clamp(0.0, 1.0);
    if (a < 0.01) return;
    final y = 90 + 34 * pose.sweatSlide;
    const x = 236.0;
    final drop = Path()
      ..moveTo(x, y - 13)
      ..cubicTo(x + 3, y - 7, x + 7.5, y - 3, x + 7.5, y + 1.5)
      ..arcToPoint(Offset(x - 7.5, y + 1.5), radius: const Radius.circular(7.5))
      ..cubicTo(x - 7.5, y - 3, x - 3, y - 7, x, y - 13)
      ..close();
    canvas.saveLayer(drop.getBounds().inflate(2), Paint()..color = Color.fromRGBO(0, 0, 0, a));
    canvas.drawPath(
      drop,
      _radial(drop.getBounds(), const [Color(0xFFE6F3FF), Color(0xFF8CC4FF), Color(0xFF4C93F0)], cy: 0.55),
    );
    canvas.drawOval(_oval(x - 2.5, y, 2, 3), Paint()..color = const Color(0xCCFFFFFF));
    canvas.restore();
  }

  void _paintSparkles(Canvas canvas) {
    final a = pose.sparkle.clamp(0.0, 1.0);
    if (a < 0.01) return;
    const spots = [(52.0, 64.0, 13.0), (252.0, 50.0, 15.0), (268.0, 146.0, 10.0), (36.0, 172.0, 9.0)];
    const colors = [Color(0xFFFFC233), Color(0xFFD4FF3A)];
    for (var i = 0; i < spots.length; i++) {
      final (x, y, r) = spots[i];
      final tw = 0.55 + 0.45 * math.sin(2 * math.pi * (pose.sparklePhase + i * 0.27));
      final k = r * tw;
      final star = Path()
        ..moveTo(x, y - k)
        ..quadraticBezierTo(x, y, x + k, y)
        ..quadraticBezierTo(x, y, x, y + k)
        ..quadraticBezierTo(x, y, x - k, y)
        ..quadraticBezierTo(x, y, x, y - k)
        ..close();
      canvas.drawPath(star, Paint()..color = colors[i % 2].withValues(alpha: a * (0.6 + 0.4 * tw)));
      canvas.drawCircle(Offset(x, y), k * 0.18, Paint()..color = Colors.white.withValues(alpha: a));
    }
  }

  void _paintZz(Canvas canvas) {
    final a = pose.zz.clamp(0.0, 1.0);
    if (a < 0.01) return;
    for (var i = 0; i < 3; i++) {
      final ph = (pose.zzPhase + i / 3) % 1.0;
      final r = 8 + 9 * ph;
      final c = Offset(222 + 34 * ph + 5 * math.sin(ph * 2 * math.pi), 92 - 76 * ph);
      final alpha = a * math.sin(math.pi * ph).clamp(0.0, 1.0);
      final bubble = _oval(c.dx, c.dy, r, r);
      canvas.drawOval(
        bubble,
        _radial(bubble, [
          Colors.white.withValues(alpha: alpha),
          const Color(0xFFEFFFC2).withValues(alpha: alpha),
        ], cx: 0.35),
      );
      final z = r * 0.42;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - z, c.dy - z)
          ..lineTo(c.dx + z, c.dy - z)
          ..lineTo(c.dx - z, c.dy + z)
          ..lineTo(c.dx + z, c.dy + z),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.6, r * 0.2)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = const Color(0xFF111114).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(BilloPainter old) => !identical(old.pose, pose) || old.headOnly != headOnly;
}

/// Maps a gradient laid out in a unit square onto [box] (SVG bounding-box units).
class _BoxTransform extends GradientTransform {
  const _BoxTransform(this.box);
  final Rect box;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.identity()
    ..translateByDouble(box.left, box.top, 0, 1)
    ..scaleByDouble(box.width, box.height, 1, 1);
}

import 'package:flutter/material.dart';

import '../../config/app_colors.dart';

/// The developer's avatar: a clay-style 3D bust in the same soft, gradient
/// shaded look as Billo. Swept-back hair with a high fade, dark shades with a
/// lime reflection, a sharp jaw with a boxed beard and a one-sided smirk,
/// a black turtleneck under a charcoal blazer, lit from the top-left with a
/// lime rim light on the right. Drawn on a 200 × 200 art board and scaled to
/// fit; the background is left to the caller.
class SigmaAvatarPainter extends CustomPainter {
  const SigmaAvatarPainter({this.shine = 1});

  /// 0..1 strength of the lime reflections (lens glint, rim light). The
  /// widget animates it in once.
  final double shine;

  static const double _board = 200;

  // Skin, hair and cloth ramps (light → shadow).
  static const _skin = [Color(0xFFF6D2B4), Color(0xFFE2A983), Color(0xFFB87652)];
  static const _skinShade = Color(0xFF9A5C3E);
  static const _hair = [Color(0xFF4A3A30), Color(0xFF241B16), Color(0xFF120D0A)];
  static const _beard = [Color(0xFF3A2C24), Color(0xFF1C1511)];
  static const _blazer = [Color(0xFF3A3A44), Color(0xFF1E1E25), Color(0xFF0E0E12)];
  static const _knit = [Color(0xFF26262C), Color(0xFF0B0B0E)];
  static const _frame = Color(0xFF0A0A0C);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / _board;
    canvas
      ..save()
      ..translate((size.width - _board * s) / 2, (size.height - _board * s) / 2)
      ..scale(s);
    _backGlow(canvas);
    _torso(canvas);
    _neck(canvas);
    _ears(canvas);
    _face(canvas);
    _beardAndMouth(canvas);
    _nose(canvas);
    _hairCut(canvas);
    _shades(canvas);
    _rimLight(canvas);
    canvas.restore();
  }

  // ------------------------------------------------------------------ helpers

  static Paint _radial(
    Rect box,
    List<Color> colors, {
    Alignment center = const Alignment(-0.35, -0.5),
    double r = 0.95,
  }) => Paint()
    ..shader = RadialGradient(
      center: center,
      radius: r,
      colors: colors,
      stops: colors.length == 3 ? const [0, 0.55, 1] : null,
    ).createShader(box);

  static Paint _linear(
    Rect box,
    List<Color> colors, {
    Alignment begin = Alignment.topLeft,
    Alignment end = Alignment.bottomRight,
  }) => Paint()..shader = LinearGradient(begin: begin, end: end, colors: colors).createShader(box);

  static final Path _facePath = Path()
    ..moveTo(64, 84)
    ..cubicTo(64, 58, 80, 44, 100, 44)
    ..cubicTo(120, 44, 136, 58, 136, 84)
    ..lineTo(135, 104)
    ..cubicTo(134, 116, 130, 124, 124, 130)
    ..lineTo(112, 140)
    ..cubicTo(106, 144.5, 94, 144.5, 88, 140)
    ..lineTo(76, 130)
    ..cubicTo(70, 124, 66, 116, 65, 104)
    ..close();

  // ------------------------------------------------------------------ parts

  void _backGlow(Canvas c) {
    const centre = Offset(108, 78);
    const box = Rect.fromLTWH(18, -4, 180, 164);
    c.drawOval(
      box,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lime.withValues(alpha: 0.22 * shine),
            AppColors.lime.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: centre, radius: 92)),
    );
  }

  void _torso(Canvas c) {
    const box = Rect.fromLTWH(18, 140, 164, 70);
    // Blazer: broad, squared shoulders.
    final blazer = Path()
      ..moveTo(14, 212)
      ..cubicTo(16, 184, 26, 170, 50, 162)
      ..cubicTo(64, 157, 76, 154, 86, 152)
      ..lineTo(114, 152)
      ..cubicTo(124, 154, 136, 157, 150, 162)
      ..cubicTo(174, 170, 184, 184, 186, 212)
      ..close();
    c.drawShadow(blazer, Colors.black, 6, false);
    c.drawPath(blazer, _radial(box, _blazer, center: const Alignment(-0.5, -0.8), r: 1.1));
    // Turtleneck panel between the lapels.
    final knit = Path()
      ..moveTo(82, 150)
      ..lineTo(118, 150)
      ..lineTo(112, 212)
      ..lineTo(88, 212)
      ..close();
    c.drawPath(
      knit,
      _linear(const Rect.fromLTWH(82, 150, 36, 62), _knit, begin: Alignment.topCenter, end: Alignment.bottomCenter),
    );
    // Lapels: lighter facing with a notch.
    final lapelPaint = _linear(box, const [Color(0xFF4A4A56), Color(0xFF24242C)]);
    c.drawPath(
      Path()
        ..moveTo(82, 152)
        ..lineTo(70, 168)
        ..lineTo(78, 172)
        ..lineTo(72, 178)
        ..lineTo(88, 212)
        ..lineTo(90, 212)
        ..lineTo(85, 160)
        ..close(),
      lapelPaint,
    );
    c.drawPath(
      Path()
        ..moveTo(118, 152)
        ..lineTo(130, 168)
        ..lineTo(122, 172)
        ..lineTo(128, 178)
        ..lineTo(112, 212)
        ..lineTo(110, 212)
        ..lineTo(115, 160)
        ..close(),
      lapelPaint,
    );
    // Lime lapel pin: the brand, worn quietly.
    c.drawCircle(const Offset(132, 184), 3.4, Paint()..color = AppColors.limeDeep);
    c.drawCircle(const Offset(131.2, 183.2), 1.3, Paint()..color = AppColors.limeLight);
  }

  void _neck(Canvas c) {
    const box = Rect.fromLTWH(84, 120, 32, 40);
    final neck = RRect.fromRectAndCorners(
      box,
      bottomLeft: const Radius.circular(6),
      bottomRight: const Radius.circular(6),
    );
    c.drawRRect(neck, _linear(box, const [Color(0xFFD99C77), Color(0xFFAF6D4B)]));
    // Shadow under the jaw.
    c.drawRect(
      const Rect.fromLTWH(84, 128, 32, 12),
      Paint()
        ..color = _skinShade.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    // Turtleneck collar: a rolled band with ribs.
    const collar = Rect.fromLTWH(80, 142, 40, 16);
    c.drawRRect(
      RRect.fromRectAndRadius(collar, const Radius.circular(7)),
      _linear(collar, const [Color(0xFF2E2E35), Color(0xFF0E0E11)]),
    );
    final rib = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var x = 84.0; x < 118; x += 4) {
      c.drawLine(Offset(x, 144), Offset(x, 156), rib);
    }
  }

  void _ears(Canvas c) {
    for (final cx in [62.5, 137.5]) {
      final r = Rect.fromCenter(center: Offset(cx, 94), width: 12, height: 20);
      c.drawOval(r, _radial(r, _skin));
      c.drawOval(
        r.deflate(3.2).shift(Offset(cx < 100 ? 0.8 : -0.8, 0)),
        Paint()..color = _skinShade.withValues(alpha: 0.45),
      );
    }
  }

  void _face(Canvas c) {
    const box = Rect.fromLTWH(64, 44, 72, 101);
    c.drawPath(_facePath, _radial(box, _skin, center: const Alignment(-0.4, -0.55), r: 1.05));
    // Sculpted cheekbones and jaw shadow (light from the top-left).
    c.save();
    c.clipPath(_facePath);
    c.drawOval(
      const Rect.fromLTWH(112, 70, 40, 70),
      Paint()
        ..color = _skinShade.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    c.drawOval(
      const Rect.fromLTWH(70, 60, 26, 16),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    c.restore();
  }

  void _beardAndMouth(Canvas c) {
    final beard = Path()
      ..moveTo(65, 98)
      ..cubicTo(66, 114, 70, 124, 76, 130)
      ..lineTo(88, 140)
      ..cubicTo(94, 144.5, 106, 144.5, 112, 140)
      ..lineTo(124, 130)
      ..cubicTo(130, 124, 134, 114, 135, 98)
      ..cubicTo(132, 108, 127, 114, 119, 116)
      ..cubicTo(112, 113.5, 106, 112, 100, 112.5)
      ..cubicTo(94, 112, 88, 113.5, 81, 116)
      ..cubicTo(73, 114, 68, 108, 65, 98)
      ..close();
    const box = Rect.fromLTWH(65, 98, 70, 47);
    c.drawPath(beard, _linear(box, _beard, begin: Alignment.topCenter, end: Alignment.bottomCenter));
    // Soft top edge of the fade into skin.
    c.drawPath(
      beard,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _beard.first.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
    // Lower lip, then the smirk (higher on the right).
    c.drawOval(
      Rect.fromCenter(center: const Offset(101, 124.5), width: 13, height: 4),
      Paint()..color = const Color(0xFFB06A55),
    );
    c.drawPath(
      Path()
        ..moveTo(92, 121.5)
        ..cubicTo(97, 123.5, 104, 123, 111, 118.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF3A1E16),
    );
    // Beard sheen.
    c.drawPath(
      Path()
        ..moveTo(80, 132)
        ..quadraticBezierTo(90, 140, 100, 141),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.08),
    );
  }

  void _nose(Canvas c) {
    c.drawPath(
      Path()
        ..moveTo(102, 96)
        ..cubicTo(103, 102, 105, 106, 104.5, 109)
        ..cubicTo(102, 111, 98, 111, 95.5, 109.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round
        ..color = _skinShade.withValues(alpha: 0.55),
    );
    c.drawOval(
      Rect.fromCenter(center: const Offset(97, 104), width: 4, height: 9),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5),
    );
  }

  void _hairCut(Canvas c) {
    // High fade on the sides: a thin shadow of hair over the temples.
    final fade = Paint()
      ..color = _hair[1].withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);
    c.drawPath(
      Path()
        ..moveTo(64, 86)
        ..cubicTo(63, 74, 66, 64, 72, 58)
        ..lineTo(76, 74)
        ..cubicTo(72, 78, 68, 84, 67, 92)
        ..close(),
      fade,
    );
    c.drawPath(
      Path()
        ..moveTo(136, 86)
        ..cubicTo(137, 74, 134, 64, 128, 58)
        ..lineTo(124, 74)
        ..cubicTo(128, 78, 132, 84, 133, 92)
        ..close(),
      fade,
    );
    // Swept-back top with a confident quiff.
    final top = Path()
      ..moveTo(64, 82)
      ..cubicTo(59, 54, 71, 29, 97, 22)
      ..cubicTo(112, 19, 128, 24, 135, 35)
      ..cubicTo(141, 46, 140, 64, 136, 82)
      ..cubicTo(132, 66, 124, 57, 112, 56)
      ..cubicTo(100, 55.5, 88, 58, 80, 60)
      ..cubicTo(72, 63, 67, 70, 64, 82)
      ..close();
    const box = Rect.fromLTWH(60, 19, 81, 63);
    c.drawPath(top, _radial(box, _hair, center: const Alignment(-0.3, -0.7), r: 1.1));
    // Comb lines and sheen sweeping back.
    final strand = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    for (final (i, dy) in [0.0, 7.0, 14.0, 21.0].indexed) {
      strand.color = Colors.white.withValues(alpha: 0.16 - i * 0.03);
      c.drawPath(
        Path()
          ..moveTo(76 + dy * 0.3, 58 - dy * 0.2)
          ..cubicTo(84, 40 - dy * 0.4, 104, 30 + dy * 0.3, 128, 38 + dy * 0.6),
        strand,
      );
    }
    c.drawOval(
      const Rect.fromLTWH(82, 28, 30, 10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
  }

  void _shades(Canvas c) {
    // Brows just showing above the frames, the right one a touch raised.
    final brow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4
      ..color = _hair[1];
    c.drawLine(const Offset(73, 78), const Offset(93, 76.5), brow);
    c.drawLine(const Offset(107, 75.5), const Offset(127, 73.5), brow);

    Path lens(double cx) => Path()
      ..addRRect(
        RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(cx, 90), width: 29, height: 19),
          topLeft: const Radius.circular(5),
          topRight: const Radius.circular(5),
          bottomLeft: const Radius.circular(10),
          bottomRight: const Radius.circular(10),
        ),
      );
    final left = lens(84);
    final right = lens(116);
    // Arms to the ears and the bridge.
    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = _frame;
    c.drawLine(const Offset(69.5, 86), const Offset(63, 88), framePaint);
    c.drawLine(const Offset(130.5, 86), const Offset(137, 88), framePaint);
    c.drawPath(
      Path()
        ..moveTo(98.5, 87)
        ..quadraticBezierTo(100, 84.5, 101.5, 87),
      framePaint,
    );
    // Cast shadow on the cheeks.
    for (final l in [left, right]) {
      c.drawPath(
        l.shift(const Offset(0, 3)),
        Paint()
          ..color = _skinShade.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    }
    for (final (i, l) in [left, right].indexed) {
      final b = l.getBounds();
      c.drawPath(
        l,
        _linear(
          b,
          [
            Color.lerp(const Color(0xFF1A1F0A), AppColors.lime, 0.55 * shine)!,
            const Color(0xFF15151A),
            const Color(0xFF050506),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      );
      // Glint: a diagonal streak, brighter on the lens nearer the light.
      c.save();
      c.clipPath(l);
      c.drawLine(
        Offset(b.left + 4, b.bottom - 2),
        Offset(b.left + 14, b.top - 2),
        Paint()
          ..strokeWidth = 3.2
          ..color = Colors.white.withValues(alpha: (i == 0 ? 0.5 : 0.3) * (0.4 + 0.6 * shine)),
      );
      c.drawLine(
        Offset(b.left + 11, b.bottom - 1),
        Offset(b.left + 19, b.top + 2),
        Paint()
          ..strokeWidth = 1.2
          ..color = Colors.white.withValues(alpha: 0.25 * shine),
      );
      c.restore();
      c.drawPath(l, framePaint);
    }
  }

  void _rimLight(Canvas c) {
    if (shine <= 0) return;
    final rim = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = AppColors.lime.withValues(alpha: 0.55 * shine)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.6);
    // Jaw and cheek (below the hairline), the hair's right edge, the shoulder.
    c.save();
    c.clipRect(const Rect.fromLTWH(120, 84, 80, 116));
    c.drawPath(_facePath, rim);
    c.restore();
    c.drawPath(
      Path()
        ..moveTo(126, 27)
        ..cubicTo(136, 34, 141, 48, 139, 66),
      rim,
    );
    c.drawPath(
      Path()
        ..moveTo(150, 162)
        ..cubicTo(174, 170, 184, 184, 186, 212),
      rim,
    );
  }

  @override
  bool shouldRepaint(SigmaAvatarPainter old) => old.shine != shine;
}

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_colors.dart';
import '../../config/app_tokens.dart';
import '../../services/tilt_service.dart';

/// The app's canvas: the flat canvas colour, a light "doodle" pattern of
/// brand glyphs (phones, ticks, paws, sparkles, scan brackets, shields and
/// the brand "?") that fades down the page, one large soft lime glow near the
/// top-right (behind the hero card) and a faint midnight glow bottom-left.
/// Playful but quiet: it gives the page texture without competing with cards.
///
/// Performance: the pattern is painted once into its own [RepaintBoundary]
/// and only repaints on resize or theme change. The glows sit in a second
/// boundary and lean a few pixels with the phone ([deviceTiltProvider]); a
/// tilt event rebuilds only that layer, never [child]. Static when the OS
/// asks for reduced motion. Content contrast is unchanged: ink glyphs stay
/// under 10 % alpha (thin strokes), lime accents under 30 %, glows under 14 %.
class CanvasBackground extends StatelessWidget {
  const CanvasBackground({super.key, required this.child, this.glow = true});

  final Widget child;

  /// The lime / midnight glows. Off for dense utility pages if ever needed.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ColoredBox(
      color: p.canvas,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  key: const Key('canvasPattern'),
                  painter: DoodlePatternPainter(
                    ink: p.isDark
                        ? AppColors.white.withValues(alpha: 0.07)
                        : AppColors.midnight.withValues(alpha: 0.085),
                    accent: p.isDark
                        ? AppColors.lime.withValues(alpha: 0.16)
                        : AppColors.limeDeep.withValues(alpha: 0.30),
                  ),
                ),
              ),
            ),
          ),
          if (glow)
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(child: _Glows(dark: p.isDark)),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Lime + midnight glows that lean a little with the phone.
class _Glows extends ConsumerWidget {
  const _Glows({required this.dark});
  final bool dark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final still = Motion.reduced(context);
    final lean = still ? Offset.zero : (ref.watch(deviceTiltProvider).value ?? Offset.zero);
    return TweenAnimationBuilder<Offset>(
      tween: Tween(end: lean),
      duration: const Duration(milliseconds: 900),
      curve: Motion.standard,
      builder: (_, v, _) => CustomPaint(
        key: const Key('canvasGlows'),
        painter: GlowPainter(
          lime: AppColors.lime.withValues(alpha: dark ? 0.10 : 0.13),
          shade: dark ? AppColors.white.withValues(alpha: 0.025) : AppColors.midnight.withValues(alpha: 0.05),
          lean: v,
        ),
      ),
    );
  }
}

/// The glyphs of [DoodlePatternPainter], drawn in a 24 × 24 box.
enum Doodle { phone, tick, paw, sparkle, scan, shield, question, coin, plus, heart }

/// A light, hand-placed looking pattern of brand doodles. Tiles of [tile] px
/// each hold two glyphs at a deterministic jitter and tilt, so the page looks
/// scattered but never changes between frames. Most glyphs are thin [ink]
/// strokes; roughly one in five is a filled [accent] mark (sparkle, paw, tick)
/// for a little colour. Rows fade to 40 % strength towards the bottom.
class DoodlePatternPainter extends CustomPainter {
  DoodlePatternPainter({required this.ink, required this.accent, this.tile = 92, this.glyph = 19});

  final Color ink;
  final Color accent;

  /// Tile edge in logical px.
  final double tile;

  /// Glyph size in logical px.
  final double glyph;

  static const _inkKinds = [
    Doodle.phone,
    Doodle.tick,
    Doodle.scan,
    Doodle.shield,
    Doodle.question,
    Doodle.coin,
    Doodle.plus,
    Doodle.heart,
  ];
  static const _accentKinds = [Doodle.sparkle, Doodle.paw, Doodle.tick, Doodle.sparkle];

  /// Small stable hash → 0..1.
  static double _rand(int a, int b, int salt) {
    var h = (a * 73856093) ^ (b * 19349663) ^ (salt * 83492791);
    h = (h ^ (h >> 13)) * 1274126177;
    h = h ^ (h >> 16);
    return (h & 0xFFFF) / 0xFFFF;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cols = (size.width / tile).ceil() + 1;
    final rows = (size.height / tile).ceil() + 1;
    final x0 = (size.width - (cols - 1) * tile) / 2 - tile / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * 24 / glyph
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..style = PaintingStyle.fill;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        // Two glyphs per tile, offset like a brick pattern.
        for (var k = 0; k < 2; k++) {
          final jx = _rand(r, c, 11 + k) - 0.5;
          final jy = _rand(r, c, 23 + k) - 0.5;
          final cx = x0 + c * tile + (k == 0 ? tile * 0.28 : tile * 0.74) + jx * tile * 0.22;
          final cy = r * tile + (k == 0 ? tile * 0.30 : tile * 0.78) + jy * tile * 0.22;
          if (cy < -glyph || cy > size.height + glyph) continue;
          final fade = 1 - 0.6 * (cy / size.height).clamp(0.0, 1.0);
          final isAccent = _rand(r, c, 37 + k) < 0.2;
          final kinds = isAccent ? _accentKinds : _inkKinds;
          final kind = kinds[(_rand(r, c, 51 + k) * kinds.length).floor() % kinds.length];
          final scale = (glyph / 24) * (0.85 + 0.35 * _rand(r, c, 67 + k));
          final angle = (_rand(r, c, 79 + k) - 0.5) * 0.7;
          final color = isAccent ? accent : ink;
          stroke.color = color.withValues(alpha: color.a * fade);
          fill.color = stroke.color;
          canvas
            ..save()
            ..translate(cx, cy)
            ..rotate(angle)
            ..scale(scale)
            ..translate(-12, -12);
          _draw(canvas, kind, stroke, fill);
          canvas.restore();
        }
      }
    }
  }

  static void _draw(Canvas c, Doodle kind, Paint stroke, Paint fill) {
    switch (kind) {
      case Doodle.phone:
        c.drawRRect(RRect.fromLTRBR(7, 2.5, 17, 21.5, const Radius.circular(2.6)), stroke);
        c.drawLine(const Offset(10.8, 18.6), const Offset(13.2, 18.6), stroke);
      case Doodle.tick:
        c.drawCircle(const Offset(12, 12), 10, stroke);
        c.drawPath(
          Path()
            ..moveTo(7.6, 12.4)
            ..lineTo(10.6, 15.4)
            ..lineTo(16.6, 9.2),
          stroke,
        );
      case Doodle.paw:
        c.drawOval(Rect.fromCenter(center: const Offset(12, 15.5), width: 9, height: 7.4), fill);
        c.drawOval(Rect.fromCenter(center: const Offset(6.2, 10.4), width: 3.6, height: 4.4), fill);
        c.drawOval(Rect.fromCenter(center: const Offset(9.8, 6.6), width: 3.6, height: 4.6), fill);
        c.drawOval(Rect.fromCenter(center: const Offset(14.2, 6.6), width: 3.6, height: 4.6), fill);
        c.drawOval(Rect.fromCenter(center: const Offset(17.8, 10.4), width: 3.6, height: 4.4), fill);
      case Doodle.sparkle:
        c.drawPath(
          Path()
            ..moveTo(12, 1.5)
            ..quadraticBezierTo(13, 11, 22.5, 12)
            ..quadraticBezierTo(13, 13, 12, 22.5)
            ..quadraticBezierTo(11, 13, 1.5, 12)
            ..quadraticBezierTo(11, 11, 12, 1.5)
            ..close(),
          fill,
        );
      case Doodle.scan:
        final p = Path()
          ..moveTo(3, 8)
          ..lineTo(3, 3)
          ..lineTo(8, 3)
          ..moveTo(16, 3)
          ..lineTo(21, 3)
          ..lineTo(21, 8)
          ..moveTo(21, 16)
          ..lineTo(21, 21)
          ..lineTo(16, 21)
          ..moveTo(8, 21)
          ..lineTo(3, 21)
          ..lineTo(3, 16)
          ..moveTo(7, 12)
          ..lineTo(17, 12);
        c.drawPath(p, stroke);
      case Doodle.shield:
        c.drawPath(
          Path()
            ..moveTo(12, 2.5)
            ..lineTo(20, 5.5)
            ..cubicTo(20, 13, 17, 18.5, 12, 21.5)
            ..cubicTo(7, 18.5, 4, 13, 4, 5.5)
            ..close(),
          stroke,
        );
      case Doodle.question:
        c.drawPath(
          Path()
            ..moveTo(7.5, 8.5)
            ..cubicTo(7.5, 5, 10, 3, 12.2, 3)
            ..cubicTo(15, 3, 17, 5, 17, 7.6)
            ..cubicTo(17, 11.5, 12.2, 11.6, 12.2, 15.4),
          stroke,
        );
        c.drawCircle(const Offset(12.2, 20), 1.4, fill);
      case Doodle.coin:
        c.drawCircle(const Offset(12, 12), 9.5, stroke);
        c.drawCircle(const Offset(12, 12), 5.5, stroke);
      case Doodle.plus:
        c.drawLine(const Offset(12, 6), const Offset(12, 18), stroke);
        c.drawLine(const Offset(6, 12), const Offset(18, 12), stroke);
      case Doodle.heart:
        c.drawPath(
          Path()
            ..moveTo(12, 20)
            ..cubicTo(4, 14.5, 2.5, 10.5, 4.2, 7.2)
            ..cubicTo(6, 3.8, 10.4, 4, 12, 7.4)
            ..cubicTo(13.6, 4, 18, 3.8, 19.8, 7.2)
            ..cubicTo(21.5, 10.5, 20, 14.5, 12, 20)
            ..close(),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(DoodlePatternPainter old) =>
      old.ink != ink || old.accent != accent || old.tile != tile || old.glyph != glyph;
}

/// Fine dot grid; rows fade to 45 % strength towards the bottom of the page.
class DotGridPainter extends CustomPainter {
  DotGridPainter({required this.color, this.spacing = 22, this.radius = 0.9});

  final Color color;
  final double spacing;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;
    // Centre the grid horizontally so both edges look the same.
    final x0 = (size.width - (cols - 1) * spacing) / 2;
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = radius * 2;
    final baseAlpha = color.a;
    for (var r = 0; r < rows; r++) {
      final y = r * spacing + spacing / 2;
      final fade = 1 - 0.55 * (y / size.height).clamp(0.0, 1.0);
      paint.color = color.withValues(alpha: baseAlpha * fade);
      canvas.drawPoints(ui.PointMode.points, [for (var c = 0; c < cols; c++) Offset(x0 + c * spacing, y)], paint);
    }
  }

  @override
  bool shouldRepaint(DotGridPainter old) => old.color != color || old.spacing != spacing || old.radius != radius;
}

/// A large lime radial glow top-right and a faint shade glow bottom-left.
class GlowPainter extends CustomPainter {
  GlowPainter({required this.lime, required this.shade, this.lean = Offset.zero});

  final Color lime;
  final Color shade;

  /// -1..1 phone lean; moves the glows up to ~18 px.
  final Offset lean;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final shift = Offset(lean.dx * 18, lean.dy * 12);
    void glow(Offset c, double r, Color color) {
      final rect = Rect.fromCircle(center: c, radius: r);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color,
              color.withValues(alpha: color.a * 0.45),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(rect),
      );
    }

    final w = size.width;
    final big = math.max(w, 360.0);
    glow(Offset(w * 0.92, 150) + shift, big * 0.78, lime);
    glow(Offset(w * 0.05, size.height * 0.92) - shift * 0.6, big * 0.7, shade);
  }

  @override
  bool shouldRepaint(GlowPainter old) => old.lime != lime || old.shade != shade || old.lean != lean;
}

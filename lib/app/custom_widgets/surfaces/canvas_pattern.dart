import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_colors.dart';
import '../../config/app_tokens.dart';
import '../../services/tilt_service.dart';

/// The app's canvas: the flat canvas colour, a fine dot grid that fades down
/// the page, one large soft lime glow near the top-right (behind the hero
/// card) and a faint midnight glow bottom-left. Premium, quiet, never busy.
///
/// Performance: the dot grid is painted once into its own [RepaintBoundary]
/// and only repaints on resize or theme change. The glows sit in a second
/// boundary and lean a few pixels with the phone ([deviceTiltProvider]); a
/// tilt event rebuilds only that layer, never [child]. Static when the OS
/// asks for reduced motion. Content contrast is unchanged: dots stay under
/// 7 % alpha and the glows under 14 %.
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
                  key: const Key('canvasDots'),
                  painter: DotGridPainter(
                    color: p.isDark ? AppColors.white.withValues(alpha: 0.06) : p.textTertiary.withValues(alpha: 0.07),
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

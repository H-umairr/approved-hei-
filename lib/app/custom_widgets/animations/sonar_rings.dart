import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_tokens.dart';

/// Hairline rings that swell out from a centre and fade (AntiBott's splash
/// sonar). Used on the splash, the breathing Scan disc and the result stamp.
class SonarPainter extends CustomPainter {
  SonarPainter(this.t, this.color, this.inner, {this.rings = 3, this.maxAlpha = 0.42, this.strokeWidth = 1.4});
  final double t;
  final Color color;
  final double inner;
  final int rings;
  final double maxAlpha;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    for (var i = 0; i < rings; i++) {
      final k = (t + i / rings) % 1.0;
      final r = inner * 0.86 + k * (outer - inner * 0.86);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth
          ..color = color.withValues(alpha: math.max(0, (1 - k) * maxAlpha)),
      );
    }
  }

  @override
  bool shouldRepaint(SonarPainter o) => o.t != t || o.color != color || o.inner != inner;
}

/// Looping sonar rings behind [child]. Still (no rings) under reduce motion or
/// when [active] is false.
class SonarRings extends StatefulWidget {
  const SonarRings({
    super.key,
    required this.size,
    required this.inner,
    required this.color,
    this.rings = 3,
    this.active = true,
    this.period = const Duration(milliseconds: 2600),
    this.maxAlpha = 0.42,
    this.strokeWidth = 1.4,
    this.child,
  });

  final double size;
  final double inner;
  final Color color;
  final int rings;
  final bool active;
  final Duration period;
  final double maxAlpha;
  final double strokeWidth;
  final Widget? child;

  @override
  State<SonarRings> createState() => _SonarRingsState();
}

class _SonarRingsState extends State<SonarRings> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SonarRings old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) _sync();
  }

  void _sync() {
    if (widget.active && !Motion.reduced(context)) {
      if (!_c.isAnimating) _c.repeat();
    } else {
      _c.stop();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final show = widget.active && !Motion.reduced(context);
    return SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          if (show)
            RepaintBoundary(
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(
                  size: Size.square(widget.size),
                  painter: SonarPainter(
                    _c.value,
                    widget.color,
                    widget.inner,
                    rings: widget.rings,
                    maxAlpha: widget.maxAlpha,
                    strokeWidth: widget.strokeWidth,
                  ),
                ),
              ),
            ),
          ?widget.child,
        ],
      ),
    );
  }
}

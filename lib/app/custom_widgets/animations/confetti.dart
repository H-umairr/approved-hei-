import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_tokens.dart';

/// Light, one-shot confetti burst for an Approved result (spec §5.5). About
/// 36 paper bits fall and fade within ~1.8 s. Draws nothing under reduce
/// motion or when [play] is false.
class Confetti extends StatefulWidget {
  const Confetti({super.key, this.play = true, this.count = 36, this.seed = 7});
  final bool play;
  final int count;
  final int seed;

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
  late final List<_Bit> _bits = _makeBits();

  List<_Bit> _makeBits() {
    final r = math.Random(widget.seed);
    const colors = [AppColors.white, Color(0xFFFFD54F), Color(0xFF7CE3A1), Color(0xFF8FB8FF), Color(0xFFFF9FB2)];
    return List.generate(widget.count, (_) {
      return _Bit(
        x: r.nextDouble(),
        drift: (r.nextDouble() - 0.5) * 0.3,
        delay: r.nextDouble() * 0.25,
        speed: 0.75 + r.nextDouble() * 0.5,
        spin: (r.nextDouble() - 0.5) * 12,
        w: 4 + r.nextDouble() * 4,
        h: 6 + r.nextDouble() * 6,
        color: colors[r.nextInt(colors.length)],
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.play && !Motion.reduced(context) && !_c.isAnimating && _c.value == 0) _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.play || Motion.reduced(context)) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) => _c.value == 0 || _c.isCompleted
          ? const SizedBox.shrink()
          : CustomPaint(painter: _ConfettiPainter(_c.value, _bits), size: Size.infinite),
    );
  }
}

class _Bit {
  const _Bit({
    required this.x,
    required this.drift,
    required this.delay,
    required this.speed,
    required this.spin,
    required this.w,
    required this.h,
    required this.color,
  });
  final double x, drift, delay, speed, spin, w, h;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.t, this.bits);
  final double t;
  final List<_Bit> bits;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();
    for (final b in bits) {
      final local = ((t - b.delay) / (1 - b.delay)).clamp(0.0, 1.0);
      if (local == 0) continue;
      final y = -12 + local * b.speed * (size.height + 24);
      final x = (b.x + b.drift * local) * size.width + math.sin(local * 9 + b.spin) * 6;
      paint.color = b.color.withValues(alpha: (1 - local).clamp(0.0, 1.0) * 0.9);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(local * b.spin)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: b.w, height: b.h),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => o.t != t;
}

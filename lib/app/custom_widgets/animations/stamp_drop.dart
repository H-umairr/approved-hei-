import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../../services/sound_service.dart';

/// Rubber stamp that slams down (spec §5.5 / §8.6): scale 1.6 → 1, rotates to
/// −8°, two-cycle shake, a puff of dust, and the stamp thud at impact.
/// Under reduce motion it simply appears at its resting pose.
class StampDrop extends StatefulWidget {
  const StampDrop({
    super.key,
    required this.text,
    required this.color,
    this.delay = Duration.zero,
    this.fontSize = 26,
    this.sound = true,
  });

  final String text;
  final Color color;
  final Duration delay;
  final double fontSize;
  final bool sound;

  @override
  State<StampDrop> createState() => _StampDropState();
}

class _StampDropState extends State<StampDrop> with SingleTickerProviderStateMixin {
  static const _total = Duration(milliseconds: 900);
  // Fractions of [_total]: fall until impact, then shake and dust.
  static const _impact = 0.32;

  late final AnimationController _c = AnimationController(vsync: this, duration: _total);
  bool _thudded = false;

  @override
  void initState() {
    super.initState();
    _c.addListener(_onTick);
    Future<void>.delayed(widget.delay, () {
      if (!mounted) return;
      if (Motion.reduced(context)) {
        _c.value = 1;
        _thud();
      } else {
        _c.forward();
      }
    });
  }

  void _onTick() {
    if (!_thudded && _c.value >= _impact) _thud();
  }

  void _thud() {
    if (_thudded) return;
    _thudded = true;
    if (widget.sound) SoundService.play(Sfx.stamp);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final label = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border.all(color: widget.color, width: 3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        widget.text,
        maxLines: 1,
        style: AppTextStyles.title.copyWith(
          color: widget.color,
          fontSize: widget.fontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.5,
          height: 1.1,
        ),
      ),
    );

    return AnimatedBuilder(
      animation: _c,
      child: label,
      builder: (context, child) {
        final t = _c.value;
        if (t == 0) return Opacity(opacity: 0, child: child);
        final fall = Motion.standard.transform((t / _impact).clamp(0.0, 1.0));
        final after = ((t - _impact) / (1 - _impact)).clamp(0.0, 1.0);
        final scale = 1.6 - 0.6 * fall;
        final angle = -8 * math.pi / 180 * fall;
        // Two damped shake cycles after impact.
        final shake = t < _impact ? 0.0 : math.sin(after * math.pi * 4) * 3 * (1 - after);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            if (t >= _impact && after < 1)
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _DustPainter(after, widget.color))),
              ),
            Transform.translate(
              offset: Offset(shake, 0),
              child: Transform.rotate(
                angle: angle,
                child: Transform.scale(
                  scale: scale,
                  child: Opacity(opacity: (fall * 1.4).clamp(0.0, 1.0), child: child),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DustPainter extends CustomPainter {
  _DustPainter(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final spread = Curves.easeOut.transform(t);
    final paint = Paint()..color = color.withValues(alpha: (1 - t) * 0.55);
    const n = 10;
    for (var i = 0; i < n; i++) {
      final a = (i / n) * 2 * math.pi + (i.isEven ? 0.2 : -0.15);
      final rx = size.width / 2 + 6 + spread * 18;
      final ry = size.height / 2 + 4 + spread * 12;
      final p = c + Offset(math.cos(a) * rx, math.sin(a) * ry);
      canvas.drawCircle(p, (i.isEven ? 2.4 : 1.6) * (1 - t * 0.5), paint);
    }
  }

  @override
  bool shouldRepaint(_DustPainter o) => o.t != t || o.color != color;
}

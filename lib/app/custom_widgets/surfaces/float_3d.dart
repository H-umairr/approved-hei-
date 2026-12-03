import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../config/app_tokens.dart';
import '../../services/tilt_service.dart';

/// Makes its child feel like a real object (AntiBott's `HeroObject` motion):
/// an idle bob (2.2% of [size]) with a micro-rotation (0.014 rad) on a 5.6 s
/// loop, offset by [phase] so a screen of objects never moves in lock-step,
/// plus an optional lean that follows the phone's tilt ([gyro]).
/// Still when the OS asks for reduced motion.
class Float3D extends ConsumerStatefulWidget {
  const Float3D({
    super.key,
    required this.child,
    required this.size,
    this.phase = 0,
    this.float = true,
    this.gyro = false,
    this.maxTilt = 0.18,
  });

  final Widget child;

  /// The object's size; the bob scales with it.
  final double size;

  /// 0..1 — where in the loop this object starts.
  final double phase;

  /// Idle bob + micro-rotation. Off for lists and anything repeated.
  final bool float;

  /// Lean with the phone. Only for one hero object per screen.
  final bool gyro;

  /// Radians of lean at a full tilt.
  final double maxTilt;

  @override
  ConsumerState<Float3D> createState() => _Float3DState();
}

class _Float3DState extends ConsumerState<Float3D> with SingleTickerProviderStateMixin {
  static const _period = 5600;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _period),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Float3D old) {
    super.didUpdateWidget(old);
    if (old.float != widget.float || old.phase != widget.phase) _sync();
  }

  void _sync() {
    if (widget.float && !Motion.reduced(context)) {
      if (!_c.isAnimating) {
        _c.repeat(period: Duration(milliseconds: _period + (widget.phase * 600).round()));
      }
    } else {
      _c
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = Motion.reduced(context);
    Widget art = RepaintBoundary(child: widget.child);

    if (widget.float && !still) {
      final phase = widget.phase * 2 * math.pi;
      art = AnimatedBuilder(
        animation: _c,
        child: art,
        builder: (_, child) {
          final v = math.sin(_c.value * 2 * math.pi + phase);
          return Transform.translate(
            offset: Offset(0, v * widget.size * 0.022),
            child: Transform.rotate(angle: v * 0.014, child: child),
          );
        },
      );
    }

    if (widget.gyro && !still) {
      final lean = ref.watch(deviceTiltProvider).value ?? Offset.zero;
      art = TweenAnimationBuilder<Offset>(
        tween: Tween(end: lean),
        duration: Motion.slow,
        curve: Motion.standard,
        child: art,
        builder: (_, v, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateX(-v.dy * widget.maxTilt)
            ..rotateY(v.dx * widget.maxTilt),
          child: child,
        ),
      );
    }

    return art;
  }
}

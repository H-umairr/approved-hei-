import 'package:flutter/material.dart';

import '../../config/app_tokens.dart';
import '../../mvvm/model/pta_status.dart';
import '../surfaces/float_3d.dart';
import 'billo_painter.dart';
import 'billo_pose.dart';

export '../../mvvm/model/pta_status.dart' show BilloMood;

/// Billo, the cat detective (spec §7.1): a layered, gradient-shaded vector
/// mascot whose parts move in code.
///
/// | mood | motion |
/// |---|---|
/// | idle | breathing 1.0↔1.02 over 3 s, blink every 3–5 s, tail sway, lens glint every 6 s |
/// | thinking | lens sweeps left-right, eyes follow |
/// | happy | hop, eyes become arcs, sparkles |
/// | worried | ears droop, sweat drop slides |
/// | shocked | fur puff (1.08), pupils shrink |
/// | sleepy | eyes closed, "z" bubbles |
///
/// Mood changes cross-fade between the two living poses. Under reduced motion
/// Billo holds the mood's still pose and runs no tickers. Tickers are muted
/// automatically while [TickerMode] is off (e.g. an offstage tab).
class Billo extends StatefulWidget {
  const Billo({super.key, this.mood = BilloMood.idle, this.size = 120, this.float = true});

  final BilloMood mood;

  /// Width and height of the square Billo is painted into.
  final double size;

  /// Idle bob + micro-rotation (see [Float3D]). Off for lists.
  final bool float;

  @override
  State<Billo> createState() => _BilloState();
}

class _BilloState extends State<Billo> with TickerProviderStateMixin {
  /// A 60 s clock; every Billo loop divides 60 evenly.
  static const _period = 60.0;
  late final AnimationController _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60));
  late final AnimationController _blend = AnimationController(vsync: this, duration: Motion.slow, value: 1);
  late BilloMood _from = widget.mood;
  bool _still = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = Motion.reduced(context);
    if (_still) {
      _clock.stop();
      _blend
        ..stop()
        ..value = 1;
    } else if (!_clock.isAnimating) {
      _clock.repeat();
    }
  }

  @override
  void didUpdateWidget(Billo old) {
    super.didUpdateWidget(old);
    if (old.mood != widget.mood) {
      // Mid-tween changes start from whichever mood was more visible.
      _from = _blend.value < 0.5 ? _from : old.mood;
      if (_still) {
        _blend.value = 1;
      } else {
        _blend.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _blend.dispose();
    super.dispose();
  }

  BilloPose _pose() {
    if (_still) return BilloPose.of(widget.mood, 0, still: true);
    final t = _clock.value * _period;
    final to = BilloPose.of(widget.mood, t);
    final k = Motion.emphasized.transform(_blend.value);
    if (k >= 1 || _from == widget.mood) return to;
    return BilloPose.lerp(BilloPose.of(_from, t), to, k);
  }

  @override
  Widget build(BuildContext context) {
    Widget art = RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge([_clock, _blend]),
        builder: (_, _) => CustomPaint(size: Size.square(widget.size), painter: BilloPainter(_pose())),
      ),
    );
    if (widget.float) {
      art = Float3D(size: widget.size, phase: 0.37, child: art);
    }
    return Semantics(
      label: 'Billo',
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(dimension: widget.size, child: art),
    );
  }
}

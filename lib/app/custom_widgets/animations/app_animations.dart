import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../config/app_colors.dart';
import '../../config/app_formatters.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';

/// Soft entrance used across the app (AntiBott): fade + short upward drift,
/// staggered by [index]. Respects the OS "reduce motion" setting.
extension RevealX on Widget {
  Widget reveal(BuildContext context, {int index = 0, Duration? delay, double offset = 14}) {
    if (Motion.reduced(context)) return this;
    final d = delay ?? Motion.stagger * index.clamp(0, 14);
    return animate(delay: d)
        .fadeIn(duration: Motion.reveal, curve: Motion.standard)
        .moveY(begin: offset, end: 0, duration: Motion.reveal, curve: Motion.emphasized);
  }

  /// Springy pop for badges, chips, discs and success marks.
  Widget pop(BuildContext context, {Duration delay = Duration.zero, double from = 0.6}) {
    if (Motion.reduced(context)) return this;
    return animate(delay: delay)
        .fadeIn(duration: Motion.fast)
        .scale(begin: Offset(from, from), end: const Offset(1, 1), duration: Motion.slow, curve: Motion.spring);
  }
}

/// Staggered column: every child [reveal]s in order.
class StaggeredColumn extends StatelessWidget {
  const StaggeredColumn({
    super.key,
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
    this.spacing = 0,
  });
  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;
  final double spacing;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: crossAxisAlignment,
    mainAxisSize: MainAxisSize.min,
    spacing: spacing,
    children: [for (var i = 0; i < children.length; i++) children[i].reveal(context, index: i)],
  );
}

/// Number that counts to its value (tabular, never jumps width).
class AnimatedCount extends StatelessWidget {
  const AnimatedCount({
    super.key,
    required this.value,
    required this.style,
    this.duration = const Duration(milliseconds: 900),
    this.format,
    this.suffix = '',
  });
  final int value;
  final TextStyle style;
  final Duration duration;
  final String Function(int)? format;
  final String suffix;

  String _text(int v) => '${format?.call(v) ?? '$v'}$suffix';

  @override
  Widget build(BuildContext context) {
    final s = style.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);
    if (Motion.reduced(context)) return Text(_text(value), style: s);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Motion.emphasized,
      builder: (_, v, _) => Text(_text(v.round()), style: s),
    );
  }
}

/// Rupee count-up: `Rs 98,674`.
class AnimatedRupees extends StatelessWidget {
  const AnimatedRupees(
    this.value, {
    super.key,
    required this.style,
    this.duration = const Duration(milliseconds: 1100),
  });
  final int value;
  final TextStyle style;
  final Duration duration;

  @override
  Widget build(BuildContext context) =>
      AnimatedCount(value: value, style: style, duration: duration, format: formatPkr);
}

/// Live dot with a breathing ring — "refreshing", "running".
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.color, this.size = 8});
  final Color color;
  final double size;
  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Motion.reduced(context) ? _c.stop() : _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s * 2.6,
      height: s * 2.6,
      child: AnimatedBuilder(
        animation: _c,
        builder: (_, _) => CustomPaint(painter: _PulsePainter(_c.value, widget.color, s)),
      ),
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t, this.color, this.dot);
  final double t;
  final Color color;
  final double dot;
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ring = Curves.easeOut.transform(t);
    canvas.drawCircle(c, dot / 2 + ring * dot * 0.8, Paint()..color = color.withValues(alpha: (1 - ring) * 0.35));
    canvas.drawCircle(c, dot / 2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PulsePainter o) => o.t != t || o.color != color;
}

/// Skeleton block with a soft opacity pulse (no shimmer gradient).
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = Radii.xs});
  final double? width;
  final double height;
  final double radius;
  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: context.palette.fill, borderRadius: BorderRadius.circular(radius)),
    );
    if (Motion.reduced(context)) return box;
    return box
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .fade(begin: 1, end: 0.45, duration: const Duration(milliseconds: 900), curve: Curves.easeInOut);
  }
}

/// Ring that fills — batch progress, WeBOC wait.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 56,
    this.stroke = 4,
    this.color,
    this.track,
    this.child,
  });
  final double value;
  final double size;
  final double stroke;
  final Color? color;
  final Color? track;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value.clamp(0, 1).toDouble()),
        duration: Motion.slow,
        curve: Motion.standard,
        builder: (_, v, child) => CustomPaint(
          painter: _RingPainter(v, color ?? p.primary, track ?? p.fill, stroke),
          child: Center(child: child),
        ),
        child: child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.v, this.color, this.track, this.stroke);
  final double v;
  final Color color;
  final Color track;
  final double stroke;
  @override
  void paint(Canvas canvas, Size size) {
    final r = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(r, 0, 2 * math.pi, false, base..color = track);
    if (v > 0) canvas.drawArc(r, -math.pi / 2, 2 * math.pi * v, false, base..color = color);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.track != track;
}

/// Caption that slides up when its text changes ("WeBOC se tax la rahe hain…").
class StatusLine extends StatelessWidget {
  const StatusLine(this.text, {super.key, this.color, this.textAlign = TextAlign.center});
  final String text;
  final Color? color;
  final TextAlign textAlign;
  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.base,
    transitionBuilder: (c, a) => FadeTransition(
      opacity: a,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
        child: c,
      ),
    ),
    child: Text(
      text,
      key: ValueKey(text),
      style: AppTextStyles.body.copyWith(color: color ?? context.palette.textSecondary),
      textAlign: textAlign,
    ),
  );
}

/// Horizontal shake when [trigger] changes to a new non-null value — an
/// invalid IMEI or a rejected paste. The child keeps its state (focus).
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});
  final Object? trigger;
  final Widget child;
  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.trigger != null && widget.trigger != old.trigger && !Motion.reduced(context)) _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (_, child) =>
        Transform.translate(offset: Offset(math.sin(_c.value * math.pi * 5) * 7 * (1 - _c.value), 0), child: child),
  );
}

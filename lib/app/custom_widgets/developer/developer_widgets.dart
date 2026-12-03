import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_about.dart';
import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../buttons/pressable.dart';

/// Midnight surface with one slow-drifting lime glow and a faint dot grid —
/// the "studio" light behind the developer hero and the credit card.
/// [shift] moves the glow (used for scroll parallax).
class MidnightGlow extends StatefulWidget {
  const MidnightGlow({super.key, this.child, this.shift = 0, this.grid = true, this.intensity = 1});
  final Widget? child;

  /// Extra vertical offset of the glow, in logical px.
  final double shift;
  final bool grid;

  /// 0..1 strength of the lime light.
  final double intensity;

  @override
  State<MidnightGlow> createState() => _MidnightGlowState();
}

class _MidnightGlowState extends State<MidnightGlow> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 18));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c
        ..stop()
        ..value = 0.15;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _GlowPainter(_c, shift: widget.shift, grid: widget.grid, intensity: widget.intensity),
      child: widget.child,
    ),
  );
}

class _GlowPainter extends CustomPainter {
  _GlowPainter(this.anim, {required this.shift, required this.grid, required this.intensity}) : super(repaint: anim);
  final Animation<double> anim;
  final double shift;
  final bool grid;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.midnightRaised, AppColors.midnight, AppColors.midnightDeep],
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );
    final t = anim.value * 2 * math.pi;
    final r = size.longestSide * 0.62;
    final c = Offset(size.width * (0.78 + 0.08 * math.sin(t)), size.height * (0.08 + 0.06 * math.cos(t * 1.3)) + shift);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppColors.lime.withValues(alpha: 0.20 * intensity),
            AppColors.lime.withValues(alpha: 0.05 * intensity),
            AppColors.lime.withValues(alpha: 0),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    if (!grid) return;
    const gap = 24.0;
    final dot = Paint();
    for (var y = gap / 2; y < size.height; y += gap) {
      dot.color = Colors.white.withValues(alpha: 0.055 * (1 - y / size.height));
      for (var x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.8, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_GlowPainter old) =>
      old.shift != shift || old.grid != grid || old.intensity != intensity || old.anim != anim;
}

/// Plays a 0→1 "draw-in" once, after [delay]. Already drawn under reduce
/// motion or when [animate] is false.
mixin _DrawIn<T extends StatefulWidget> on State<T>, SingleTickerProviderStateMixin<T> {
  late final AnimationController draw = AnimationController(vsync: this, duration: drawDuration);
  Duration get drawDuration;
  Duration get drawDelay;
  bool get drawAnimated;
  bool _queued = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!drawAnimated || Motion.reduced(context)) {
      _timer?.cancel();
      draw.value = 1;
    } else if (!_queued) {
      _queued = true;
      _timer = Timer(drawDelay, draw.forward);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    draw.dispose();
    super.dispose();
  }
}

/// The "UH" monogram: a midnight squircle whose lime ring draws itself in
/// around the initials.
class Monogram extends StatefulWidget {
  const Monogram({super.key, this.size = 88, this.animate = true, this.delay = const Duration(milliseconds: 150)});
  final double size;
  final bool animate;
  final Duration delay;

  @override
  State<Monogram> createState() => _MonogramState();
}

class _MonogramState extends State<Monogram> with SingleTickerProviderStateMixin, _DrawIn<Monogram> {
  @override
  Duration get drawDuration => const Duration(milliseconds: 1100);
  @override
  Duration get drawDelay => widget.delay;
  @override
  bool get drawAnimated => widget.animate;

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final r = BorderRadius.circular(s * 0.3);
    return Semantics(
      label: AppDeveloper.name,
      image: true,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: s,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2C2C33), AppColors.midnight],
            ),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: 0.35), blurRadius: s * 0.3, offset: Offset(0, s * 0.08)),
              BoxShadow(color: AppColors.lime.withValues(alpha: 0.12), blurRadius: s * 0.5),
            ],
          ),
          child: AnimatedBuilder(
            animation: draw,
            builder: (_, _) {
              final t = Motion.emphasized.transform(draw.value);
              return CustomPaint(
                painter: _MonogramRingPainter(t, radius: s * 0.3, stroke: math.max(1.4, s * 0.024)),
                child: Center(
                  child: Opacity(
                    opacity: Curves.easeOut.transform((draw.value * 1.6).clamp(0.0, 1.0)),
                    child: Text.rich(
                      TextSpan(
                        children: [
                          const TextSpan(text: AppDeveloper.initials),
                          TextSpan(
                            text: '.',
                            style: TextStyle(color: AppColors.lime.withValues(alpha: t)),
                          ),
                        ],
                      ),
                      textScaler: TextScaler.noScaling,
                      style: AppTextStyles.wordmark(s * 0.34).copyWith(color: Colors.white, height: 1),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _MonogramRingPainter extends CustomPainter {
  _MonogramRingPainter(this.t, {required this.radius, required this.stroke});
  final double t;
  final double radius;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final inset = stroke * 2.2;
    final rr = RRect.fromRectAndRadius((Offset.zero & size).deflate(inset), Radius.circular(radius - inset));
    final path = Path()..addRRect(rr);
    final metric = path.computeMetrics().first;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = AppColors.lime.withValues(alpha: 0.9);
    canvas.drawPath(metric.extractPath(0, metric.length * t), paint);
  }

  @override
  bool shouldRepaint(_MonogramRingPainter old) => old.t != t || old.stroke != stroke;
}

/// A hand-drawn lime underline that writes itself in under the name.
class SignatureStroke extends StatefulWidget {
  const SignatureStroke({
    super.key,
    this.width = 220,
    this.animate = true,
    this.delay = const Duration(milliseconds: 520),
  });
  final double width;
  final bool animate;
  final Duration delay;

  @override
  State<SignatureStroke> createState() => _SignatureStrokeState();
}

class _SignatureStrokeState extends State<SignatureStroke>
    with SingleTickerProviderStateMixin, _DrawIn<SignatureStroke> {
  @override
  Duration get drawDuration => const Duration(milliseconds: 1000);
  @override
  Duration get drawDelay => widget.delay;
  @override
  bool get drawAnimated => widget.animate;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedBuilder(
      animation: draw,
      builder: (_, _) => CustomPaint(
        size: Size(widget.width, widget.width * 0.11),
        painter: _SignaturePainter(Curves.easeInOutCubic.transform(draw.value)),
      ),
    ),
  );
}

class _SignaturePainter extends CustomPainter {
  _SignaturePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0) return;
    final w = size.width;
    final h = size.height;
    // One confident swoosh with a small return flick at the end.
    final path = Path()
      ..moveTo(w * 0.02, h * 0.70)
      ..cubicTo(w * 0.22, h * 0.30, w * 0.50, h * 0.95, w * 0.74, h * 0.48)
      ..cubicTo(w * 0.84, h * 0.28, w * 0.93, h * 0.22, w * 0.98, h * 0.34)
      ..cubicTo(w * 0.94, h * 0.46, w * 0.88, h * 0.58, w * 0.83, h * 0.66);
    final metrics = path.computeMetrics().toList();
    final total = metrics.fold<double>(0, (a, m) => a + m.length);
    var left = total * t;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, h * 0.16)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = AppColors.lime;
    for (final PathMetric m in metrics) {
      if (left <= 0) break;
      canvas.drawPath(m.extractPath(0, math.min(left, m.length)), paint);
      left -= m.length;
    }
  }

  @override
  bool shouldRepaint(_SignaturePainter old) => old.t != t;
}

/// Where a contact leads.
enum DevLink {
  whatsapp('WhatsApp', AppDeveloper.phoneDisplay),
  email('Email', AppDeveloper.email),
  linkedin('LinkedIn', 'in/${AppDeveloper.linkedinHandle}'),
  instagram('Instagram', '@${AppDeveloper.instagramHandle}');

  const DevLink(this.title, this.handle);
  final String title;
  final String handle;

  String get url => switch (this) {
    DevLink.whatsapp => AppDeveloper.whatsappUrl,
    DevLink.email => AppDeveloper.emailUrl,
    DevLink.linkedin => AppDeveloper.linkedinUrl,
    DevLink.instagram => AppDeveloper.instagramUrl,
  };

  /// What a long-press copies.
  String get copyText => switch (this) {
    DevLink.whatsapp => AppDeveloper.phoneDisplay,
    DevLink.email => AppDeveloper.email,
    DevLink.linkedin => AppDeveloper.linkedinUrl,
    DevLink.instagram => AppDeveloper.instagramUrl,
  };
}

/// A monochrome glyph for a contact (drawn, not a copied logo file).
class DevGlyph extends StatelessWidget {
  const DevGlyph(this.link, {super.key, this.size = 22, this.color = Colors.white});
  final DevLink link;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final s = size;
    return SizedBox.square(
      dimension: s,
      child: Center(
        child: switch (link) {
          DevLink.linkedin => Text(
            'in',
            textScaler: TextScaler.noScaling,
            style: AppTextStyles.wordmark(s * 0.82).copyWith(color: color, height: 1, letterSpacing: -0.5),
          ),
          DevLink.instagram => CustomPaint(size: Size.square(s * 0.86), painter: _InstaGlyph(color)),
          DevLink.whatsapp => Icon(LucideIcons.messageCircle, color: color, size: s * 0.92),
          DevLink.email => Icon(LucideIcons.mail, color: color, size: s * 0.92),
        },
      ),
    );
  }
}

class _InstaGlyph extends CustomPainter {
  const _InstaGlyph(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.09
      ..color = color;
    final box = (Offset.zero & size).deflate(s * 0.06);
    canvas.drawRRect(RRect.fromRectAndRadius(box, Radius.circular(s * 0.28)), stroke);
    canvas.drawCircle(size.center(Offset.zero), s * 0.2, stroke);
    canvas.drawCircle(Offset(s * 0.74, s * 0.26), s * 0.055, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_InstaGlyph old) => old.color != color;
}

/// Compact "Designed & developed by Umair Hashmi" card for About and
/// Settings. Opens the developer screen.
class DeveloperCreditCard extends StatelessWidget {
  const DeveloperCreditCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(Radii.xl);
    return Pressable(
      onTap: onTap,
      semanticLabel: '${AppDeveloper.credit} ${AppDeveloper.name}. Developer ka page kholein',
      borderRadius: r,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: r,
          boxShadow: [
            BoxShadow(
              color: AppColors.midnight.withValues(alpha: p.isDark ? 0.5 : 0.22),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: r,
          child: MidnightGlow(
            grid: false,
            intensity: 0.8,
            child: Container(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, Space.md),
              decoration: BoxDecoration(
                borderRadius: r,
                border: Border.all(color: Colors.white.withValues(alpha: p.isDark ? 0.1 : 0.04)),
              ),
              child: Row(
                children: [
                  const Monogram(size: 52, animate: false),
                  const SizedBox(width: Space.sm + 2),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppDeveloper.credit.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.1),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          AppDeveloper.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.wordmark(21).copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Apps, design aur contact',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(color: AppColors.midnightHint),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.lime,
                      shape: BoxShape.circle,
                      boxShadow: [BoxShadow(color: AppColors.lime.withValues(alpha: 0.35), blurRadius: 14)],
                    ),
                    child: const Icon(LucideIcons.arrowUpRight, color: AppColors.midnight, size: 19),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

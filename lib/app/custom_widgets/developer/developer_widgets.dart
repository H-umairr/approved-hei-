import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_about.dart';
import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../buttons/pressable.dart';

/// Deep ink backdrop with slow-drifting cobalt / mint / violet light and a
/// faint dot grid — the "studio" feel behind the developer hero.
class AuroraBackdrop extends StatefulWidget {
  const AuroraBackdrop({super.key, this.child});
  final Widget? child;

  @override
  State<AuroraBackdrop> createState() => _AuroraBackdropState();
}

class _AuroraBackdropState extends State<AuroraBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 16));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (Motion.reduced(context)) {
      _c
        ..stop()
        ..value = 0.3;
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
    child: CustomPaint(painter: _AuroraPainter(_c), child: widget.child),
  );
}

class _AuroraPainter extends CustomPainter {
  _AuroraPainter(this.anim) : super(repaint: anim);
  final Animation<double> anim;

  static const _base = [Color(0xFF070D24), Color(0xFF0F1A3A)];
  static const _blobs = [
    (Color(0xFF2F62F5), 0.62, 0.0, 0.22, 0.30),
    (Color(0xFF7CF0B8), 0.42, 2.1, 0.80, 0.42),
    (Color(0xFF7B5CFF), 0.52, 4.2, 0.55, 0.85),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _base,
        ).createShader(rect),
    );
    final t = anim.value * 2 * math.pi;
    final r = size.longestSide * 0.55;
    for (final (color, alpha, phase, cx, cy) in _blobs) {
      final c = Offset(
        size.width * (cx + 0.12 * math.sin(t + phase)),
        size.height * (cy + 0.10 * math.cos(t * 1.3 + phase)),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: alpha * 0.55),
              color.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }
    // Dot grid, fading out toward the bottom.
    const gap = 22.0;
    final dot = Paint();
    for (var y = gap / 2; y < size.height; y += gap) {
      dot.color = Colors.white.withValues(alpha: 0.07 * (1 - y / size.height));
      for (var x = gap / 2; x < size.width; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }
  }

  @override
  bool shouldRepaint(_AuroraPainter old) => false;
}

/// Glossy monogram sphere with a slowly turning light ring around it.
class MonogramOrb extends StatefulWidget {
  const MonogramOrb({super.key, this.size = 120, this.initials = AppDeveloper.initials, this.ring = true});
  final double size;
  final String initials;
  final bool ring;

  @override
  State<MonogramOrb> createState() => _MonogramOrbState();
}

class _MonogramOrbState extends State<MonogramOrb> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 6));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.ring && !Motion.reduced(context)) {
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
    final s = widget.size;
    final sphere = Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          center: Alignment(-0.35, -0.45),
          radius: 1.05,
          colors: [Color(0xFF7FA2FF), Color(0xFF2F62F5), Color(0xFF1534A4), Color(0xFF0B1F6B)],
          stops: [0, 0.38, 0.78, 1],
        ),
        boxShadow: [
          BoxShadow(color: AppColors.cobalt.withValues(alpha: 0.55), blurRadius: s * 0.35, offset: Offset(0, s * 0.12)),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Specular highlight.
          Positioned(
            top: s * 0.1,
            left: s * 0.2,
            child: Container(
              width: s * 0.42,
              height: s * 0.24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.all(Radius.elliptical(s * 0.21, s * 0.12)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.55), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          Text(
            widget.initials,
            style: AppTextStyles.wordmark(s * 0.34).copyWith(
              color: Colors.white,
              shadows: [
                Shadow(
                  color: const Color(0xFF0B1F6B).withValues(alpha: 0.6),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (!widget.ring) return sphere;
    final ringSize = s * 1.22;
    return SizedBox.square(
      dimension: ringSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RotationTransition(
            turns: _c,
            child: CustomPaint(
              size: Size.square(ringSize),
              painter: _RingPainter(stroke: s * 0.025),
            ),
          ),
          sphere,
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.stroke});
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke);
    canvas.drawArc(
      rect,
      0,
      2 * math.pi,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          colors: [
            AppColors.mint.withValues(alpha: 0),
            AppColors.mint,
            const Color(0xFF7FA2FF),
            const Color(0xFF7B5CFF).withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 0.6, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.stroke != stroke;
}

/// Text with a slow light sweep across it (white → mint → white).
class ShimmerText extends StatefulWidget {
  const ShimmerText(this.text, {super.key, required this.style, this.textAlign = TextAlign.center});
  final String text;
  final TextStyle style;
  final TextAlign textAlign;

  @override
  State<ShimmerText> createState() => _ShimmerTextState();
}

class _ShimmerTextState extends State<ShimmerText> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));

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
    final text = Text(
      widget.text,
      style: widget.style.copyWith(color: Colors.white),
      textAlign: widget.textAlign,
    );
    if (Motion.reduced(context)) return text;
    return AnimatedBuilder(
      animation: _c,
      child: text,
      builder: (_, child) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) => LinearGradient(
          colors: const [Colors.white, Colors.white, AppColors.mint, Color(0xFFBFD3FF), Colors.white, Colors.white],
          stops: const [0, 0.35, 0.48, 0.56, 0.68, 1],
          transform: _Slide(-1.2 + _c.value * 2.4),
        ).createShader(bounds),
        child: child,
      ),
    );
  }
}

class _Slide extends GradientTransform {
  const _Slide(this.dx);
  final double dx;
  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(bounds.width * dx, 0, 0);
}

/// Where a contact tile leads.
enum DevLink { linkedin, instagram, whatsapp, email }

/// A small glossy brand mark for a contact tile (drawn, not a copied logo file).
class BrandBadge extends StatelessWidget {
  const BrandBadge(this.link, {super.key, this.size = 44});
  final DevLink link;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = size;
    final r = BorderRadius.circular(s * 0.3);
    final (Gradient g, Color glow) = switch (link) {
      DevLink.linkedin => (
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2F8BE6), Color(0xFF0A66C2)],
        ),
        const Color(0xFF0A66C2),
      ),
      DevLink.instagram => (
        const LinearGradient(
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
          colors: [Color(0xFFFEDA75), Color(0xFFFA7E1E), Color(0xFFD62976), Color(0xFF962FBF), Color(0xFF4F5BD5)],
        ),
        const Color(0xFFD62976),
      ),
      DevLink.whatsapp => (
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5BE584), Color(0xFF1DA851)],
        ),
        const Color(0xFF25D366),
      ),
      DevLink.email => (
        const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5B86FF), Color(0xFF1638A8)],
        ),
        AppColors.cobalt,
      ),
    };
    final Widget mark = switch (link) {
      DevLink.linkedin => Text('in', style: AppTextStyles.wordmark(s * 0.46).copyWith(color: Colors.white, height: 1)),
      DevLink.instagram => Container(
        width: s * 0.56,
        height: s * 0.56,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(s * 0.17),
          border: Border.all(color: Colors.white, width: s * 0.06),
        ),
        child: Stack(
          children: [
            Center(
              child: Container(
                width: s * 0.22,
                height: s * 0.22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: s * 0.055),
                ),
              ),
            ),
            Positioned(
              top: s * 0.05,
              right: s * 0.05,
              child: Container(
                width: s * 0.07,
                height: s * 0.07,
                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              ),
            ),
          ],
        ),
      ),
      DevLink.whatsapp => Icon(LucideIcons.messageCircle, color: Colors.white, size: s * 0.52),
      DevLink.email => Icon(LucideIcons.mail, color: Colors.white, size: s * 0.48),
    };
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        borderRadius: r,
        gradient: g,
        boxShadow: [BoxShadow(color: glow.withValues(alpha: 0.38), blurRadius: s * 0.32, offset: Offset(0, s * 0.12))],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Top gloss.
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: r,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.center,
                  colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
                ),
              ),
            ),
          ),
          mark,
        ],
      ),
    );
  }
}

/// Compact "Designed & developed by Umair Hashmi" card for the bottom of
/// About and Settings. Opens the developer screen.
class DeveloperCreditCard extends StatelessWidget {
  const DeveloperCreditCard({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      semanticLabel: 'Developer: ${AppDeveloper.name}',
      borderRadius: Radii.lgAll,
      child: ClipRRect(
        borderRadius: Radii.lgAll,
        child: AuroraBackdrop(
          child: Container(
            padding: const EdgeInsets.all(Space.md),
            decoration: BoxDecoration(
              borderRadius: Radii.lgAll,
              border: Border.all(color: Colors.white.withValues(alpha: p.isDark ? 0.12 : 0.06)),
            ),
            child: Row(
              children: [
                const MonogramOrb(size: 46),
                const SizedBox(width: Space.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DESIGNED & DEVELOPED BY', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
                      const SizedBox(height: 2),
                      ShimmerText(
                        AppDeveloper.name,
                        textAlign: TextAlign.start,
                        style: AppTextStyles.headline.copyWith(fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'Contact, kaam aur aur apps',
                        style: AppTextStyles.caption.copyWith(color: Colors.white.withValues(alpha: 0.65)),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
                  child: const Icon(LucideIcons.arrowUpRight, color: Colors.white, size: 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

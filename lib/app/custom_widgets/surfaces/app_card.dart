import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_tokens.dart';
import '../buttons/pressable.dart';
import 'float_3d.dart';

/// The single plain card style: white surface, hairline border, soft shadow.
/// Tappable when [onTap] is given (press-scale + haptic via [Pressable]).
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(Space.md),
    this.radius = Radii.lg,
    this.color,
    this.shadow = true,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final bool shadow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(radius);
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: r,
        border: Border.all(color: p.border),
        boxShadow: shadow ? Elevation.soft(p.isDark) : Elevation.none,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, borderRadius: r, semanticLabel: semanticLabel, child: card);
  }
}

/// The bold midnight hero card (light canvas + dark hero): a subtle midnight
/// gradient, a glossy top sheen, a faint lime glow in the corner, a soft
/// shadow underneath, and — when [tilt] is on — a gentle lean that follows
/// the phone. Text defaults to white ([AppPalette.onHero]).
class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Space.lg),
    this.radius = Radii.xl,
    this.tilt = false,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool tilt;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(radius);
    Widget card = DecoratedBox(
      decoration: BoxDecoration(
        gradient: p.heroGradient,
        borderRadius: r,
        border: p.isDark ? Border.all(color: p.heroBorder) : null,
        boxShadow: [
          BoxShadow(
            color: (p.isDark ? Colors.black : AppColors.midnight).withValues(alpha: p.isDark ? 0.5 : 0.22),
            blurRadius: 30,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: (p.isDark ? Colors.black : AppColors.midnight).withValues(alpha: p.isDark ? 0.3 : 0.08),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: Stack(
          children: [
            // Glossy highlight: a soft white sheen across the top-left.
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: const Alignment(0.2, 0.4),
                      colors: [AppColors.white.withValues(alpha: 0.09), AppColors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Faint lime glow in the corner — the only colour on the card.
            Positioned(
              right: -90,
              top: -110,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [AppColors.lime.withValues(alpha: 0.16), AppColors.lime.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Faint ring for depth.
            Positioned(
              right: -60,
              top: -60,
              child: IgnorePointer(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white.withValues(alpha: 0.05), width: 22),
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: p.onHero),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap != null) {
      card = Pressable(onTap: onTap, borderRadius: r, semanticLabel: semanticLabel, pressedScale: 0.985, child: card);
    }
    if (tilt) card = Float3D(size: 300, float: false, gyro: true, maxTilt: 0.07, child: card);
    return card;
  }
}

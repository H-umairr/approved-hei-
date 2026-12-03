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

/// The bold cobalt hero card (light canvas + dark hero, spec §2): cobalt
/// gradient, a glossy top highlight, a cobalt glow underneath, and — when
/// [tilt] is on — a gentle lean that follows the phone.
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
        boxShadow: [
          BoxShadow(
            color: AppColors.cobalt.withValues(alpha: p.isDark ? 0.4 : 0.32),
            blurRadius: 28,
            offset: const Offset(0, 14),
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
                      colors: [AppColors.white.withValues(alpha: 0.16), AppColors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
            // Faint ring in the corner for depth.
            Positioned(
              right: -60,
              top: -60,
              child: IgnorePointer(
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white.withValues(alpha: 0.08), width: 22),
                  ),
                ),
              ),
            ),
            Padding(
              padding: padding,
              child: DefaultTextStyle.merge(
                style: TextStyle(color: p.onPrimary),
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

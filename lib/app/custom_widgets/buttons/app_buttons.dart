import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import 'pressable.dart';

/// Button fills. [primary] is the lime brand button (midnight label);
/// [ink] the strong midnight (lime in dark mode) one; [light] a white button
/// for midnight surfaces; [mint] is the legacy name for a flat lime button on
/// midnight surfaces (same colours as [primary], no glow).
enum ButtonTone { primary, ink, light, mint }

/// Big friendly button. `loading` swaps the label for a spinner and blocks taps.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.loading = false,
    this.tone = ButtonTone.primary,
    this.expand = true,
    this.height = 54,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool loading;
  final ButtonTone tone;
  final bool expand;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final (bg, fg) = switch (tone) {
      ButtonTone.primary => (p.primary, p.onPrimary),
      ButtonTone.ink => (p.inverse, p.onInverse),
      ButtonTone.light => (AppColors.white, AppColors.midnight),
      ButtonTone.mint => (AppColors.lime, AppColors.midnight),
    };
    final disabled = onPressed == null && !loading;
    final child = AnimatedSwitcher(
      duration: Motion.fast,
      child: loading
          ? CupertinoActivityIndicator(key: const ValueKey('spin'), color: fg)
          : Row(
              key: const ValueKey('label'),
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[Icon(icon, size: 19, color: fg), const SizedBox(width: 8)],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label.copyWith(color: fg),
                  ),
                ),
              ],
            ),
    );
    return Opacity(
      opacity: disabled ? 0.45 : 1,
      child: Pressable(
        onTap: loading ? null : onPressed,
        semanticLabel: label,
        borderRadius: BorderRadius.circular(Radii.lg),
        child: Container(
          height: height,
          width: expand ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: Space.lg),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(Radii.lg),
            boxShadow: tone == ButtonTone.primary && !disabled
                ? [
                    BoxShadow(
                      color: p.primaryDeep.withValues(alpha: p.isDark ? 0.22 : 0.4),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Quiet outlined button for secondary actions.
class GhostButton extends StatelessWidget {
  const GhostButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = true,
    this.color,
  });
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool expand;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final fg = color ?? p.primaryText;
    return Pressable(
      onTap: onPressed,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(Radii.lg),
      child: Container(
        height: 50,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: Space.lg),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(Radii.lg),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Round icon button (back, close, torch, share).
class IconDisc extends StatelessWidget {
  const IconDisc({
    super.key,
    required this.icon,
    required this.onTap,
    required this.semanticLabel,
    this.size = 44,
    this.background,
    this.foreground,
    this.border = true,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final String semanticLabel;
  final double size;
  final Color? background;
  final Color? foreground;
  final bool border;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: semanticLabel,
        pressedScale: 0.9,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: background ?? p.surface,
            shape: BoxShape.circle,
            border: border ? Border.all(color: p.border) : null,
          ),
          child: Icon(icon, size: size * 0.45, color: foreground ?? p.text),
        ),
      ),
    );
  }
}

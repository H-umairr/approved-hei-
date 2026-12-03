import 'package:flutter/material.dart';

import '../../config/app_tokens.dart';
import '../../services/haptic_service.dart';
import '../../services/sound_service.dart';

/// Tap surface with a soft press-scale, a haptic tick and a soft tap sound
/// (ported from AntiBott). Every tappable surface responds the same way.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius = Radii.lgAll,
    this.pressedScale = 0.97,
    this.semanticLabel,
    this.haptic = true,
    this.sound = true,
    this.selected = false,
    this.hoverColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius borderRadius;
  final double pressedScale;
  final String? semanticLabel;
  final bool haptic;
  final bool sound;
  final bool selected;
  final Color? hoverColor;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _setPressed(bool v) {
    if (_pressed == v || widget.onTap == null) return;
    setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final ink = dark ? Colors.white : Colors.black;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.semanticLabel,
      child: AnimatedScale(
        scale: _pressed && !Motion.reduced(context) ? widget.pressedScale : 1,
        duration: Motion.fast,
        curve: Motion.standard,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: widget.borderRadius,
            onTap: enabled
                ? () {
                    if (widget.haptic) HapticService.selection();
                    if (widget.sound) SoundService.play(Sfx.tap);
                    widget.onTap!();
                  }
                : null,
            onLongPress: widget.onLongPress,
            onHighlightChanged: _setPressed,
            splashFactory: NoSplash.splashFactory,
            highlightColor: ink.withValues(alpha: 0.035),
            hoverColor: widget.hoverColor ?? ink.withValues(alpha: 0.025),
            focusColor: ink.withValues(alpha: 0.05),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

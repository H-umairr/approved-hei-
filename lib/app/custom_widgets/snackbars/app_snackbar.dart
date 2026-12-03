import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_colors.dart';
import '../../config/app_keys.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../../config/responsive.dart';
import '../../services/haptic_service.dart';
import '../../services/sound_service.dart';

export '../../config/app_keys.dart' show rootMessengerKey;

enum SnackTone { success, info, warning, error }

/// Floating ink toast (ported from AntiBott), one at a time, with an optional
/// action such as Undo. Usable from anywhere — no BuildContext needed.
/// Identical messages within 3 s are dropped.
abstract final class AppSnackbar {
  static DateTime Function() clock = DateTime.now;
  static String? _lastMessage;
  static DateTime? _lastAt;

  /// Returns false when the message was a duplicate (or no messenger exists).
  static bool show(
    String message, {
    SnackTone tone = SnackTone.info,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
  }) {
    final now = clock();
    if (message == _lastMessage && _lastAt != null && now.difference(_lastAt!) < const Duration(seconds: 3)) {
      return false;
    }
    final m = rootMessengerKey.currentState;
    final ctx = rootMessengerKey.currentContext;
    if (m == null || ctx == null) return false;
    _lastMessage = message;
    _lastAt = now;

    switch (tone) {
      case SnackTone.error:
        HapticService.error();
        SoundService.play(Sfx.error);
      case SnackTone.warning:
        HapticService.warning();
        SoundService.play(Sfx.warning);
      case SnackTone.success:
        HapticService.success();
        SoundService.play(Sfx.success);
      case SnackTone.info:
        break;
    }

    final p = ctx.palette;
    final width = MediaQuery.sizeOf(ctx).width;
    final compact = LayoutSize.of(width) == LayoutSize.compact;
    final (icon, color) = switch (tone) {
      SnackTone.success => (LucideIcons.circleCheck, p.approved.solid),
      SnackTone.info => (LucideIcons.info, p.isDark ? p.primary : AppColors.cobaltLight),
      SnackTone.warning => (LucideIcons.triangleAlert, p.taxDue.solid),
      SnackTone.error => (LucideIcons.circleAlert, p.blocked.solid),
    };
    final bg = p.isDark ? p.surfaceRaised : AppColors.ink;
    final fg = p.isDark ? p.text : AppColors.white;

    m
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          width: compact ? null : 420,
          margin: compact ? const EdgeInsets.fromLTRB(16, 0, 16, 12) : null,
          dismissDirection: DismissDirection.down,
          content: Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(Radii.md),
              border: p.isDark ? Border.all(color: p.border) : null,
              boxShadow: Elevation.floating(p.isDark),
            ),
            child: Row(
              children: [
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: AppTextStyles.body.copyWith(color: fg, fontWeight: FontWeight.w600),
                  ),
                ),
                if (actionLabel != null && onAction != null)
                  TextButton(
                    onPressed: () {
                      HapticService.selection();
                      m.hideCurrentSnackBar();
                      onAction();
                    },
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.mint,
                      minimumSize: const Size(48, 40),
                      textStyle: AppTextStyles.label,
                    ),
                    child: Text(actionLabel),
                  )
                else
                  const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      );
    return true;
  }

  /// Test hook: forget the last message so dedupe starts fresh.
  @visibleForTesting
  static void reset() {
    _lastMessage = null;
    _lastAt = null;
    clock = DateTime.now;
  }
}

/// `'Saved'.showSuccess()` — kept from the LayerX template, now themed.
extension SnackbarX on String {
  bool showSuccess({String? actionLabel, VoidCallback? onAction}) =>
      AppSnackbar.show(this, tone: SnackTone.success, actionLabel: actionLabel, onAction: onAction);
  bool showError() => AppSnackbar.show(this, tone: SnackTone.error);
  bool showWarning() => AppSnackbar.show(this, tone: SnackTone.warning);
  bool showInfo({String? actionLabel, VoidCallback? onAction}) =>
      AppSnackbar.show(this, tone: SnackTone.info, actionLabel: actionLabel, onAction: onAction);
}

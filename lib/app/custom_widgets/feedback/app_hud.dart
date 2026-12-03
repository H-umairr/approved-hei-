import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_keys.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';

/// The "working on it" card in the middle of the screen (ported from AntiBott), for an action that waits and has no
/// button of its own to spin — clearing history, exporting a batch. Taps are held while it shows; it appears only if
/// the wait is noticeable (150 ms) and then stays long enough to read (500 ms).
///
///     await AppHud.run(context, () => repo.clearHistory(), label: 'History saaf ho rahi hai…');
abstract final class AppHud {
  static const appearAfter = Duration(milliseconds: 150);
  static const minVisible = Duration(milliseconds: 500);
  static const _fadeOut = Duration(milliseconds: 180);

  /// Runs [task] under the card and returns its answer (errors pass through, the card always goes).
  static Future<T> run<T>(BuildContext context, Future<T> Function() task, {required String label}) async {
    final overlay = rootNavigatorKey.currentState?.overlay ?? Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return task();
    final shown = ValueNotifier(false);
    final entry = OverlayEntry(
      builder: (_) => _Hud(label: label, shown: shown),
    );
    overlay.insert(entry);
    DateTime? since;
    final appear = Timer(appearAfter, () {
      shown.value = true;
      since = DateTime.now();
    });
    try {
      return await task();
    } finally {
      appear.cancel();
      if (since != null) {
        final left = minVisible - DateTime.now().difference(since!);
        if (!left.isNegative) await Future<void>.delayed(left);
        shown.value = false;
        await Future<void>.delayed(_fadeOut);
      }
      entry.remove();
      shown.dispose();
    }
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.label, required this.shown});
  final String label;
  final ValueListenable<bool> shown;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ValueListenableBuilder<bool>(
      valueListenable: shown,
      builder: (context, on, _) => Stack(
        children: [
          // Holds taps from the first frame, visible or not: the action is already under way.
          const ModalBarrier(dismissible: false, color: Colors.transparent),
          IgnorePointer(
            child: AnimatedOpacity(
              opacity: on ? 1 : 0,
              duration: AppHud._fadeOut,
              child: ColoredBox(
                color: AppColors.ink.withValues(alpha: p.isDark ? 0.5 : 0.24),
                child: Center(
                  child: AnimatedScale(
                    scale: on ? 1 : 0.94,
                    duration: const Duration(milliseconds: 220),
                    curve: Motion.standard,
                    child: Semantics(
                      liveRegion: true,
                      label: label,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 148, maxWidth: 240),
                        padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.md),
                        decoration: BoxDecoration(
                          color: p.surfaceRaised,
                          borderRadius: Radii.lgAll,
                          border: p.isDark ? Border.all(color: p.border) : null,
                          boxShadow: Elevation.floating(p.isDark),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CupertinoActivityIndicator(radius: 14, color: p.primary),
                            const SizedBox(height: Space.sm),
                            Material(
                              type: MaterialType.transparency,
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: AppTextStyles.body.copyWith(color: p.text, fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

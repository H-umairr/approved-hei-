import 'package:flutter/material.dart';

import '../../config/app_colors.dart';
import '../../config/app_strings.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../animations/app_animations.dart';
import '../buttons/app_buttons.dart';
import '../mascot/billo.dart';

/// Empty state: sleepy Billo, a line, an optional action (spec §8).
class EmptyView extends StatelessWidget {
  const EmptyView({super.key, required this.title, this.message, this.actionLabel, this.onAction, this.icon});
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => _StateBody(
    mood: BilloMood.sleepy,
    title: title,
    message: message,
    action: actionLabel != null && onAction != null
        ? PrimaryButton(label: actionLabel!, icon: icon, onPressed: onAction, expand: false)
        : null,
  );
}

/// Error state: worried Billo, what happened, "Dobara try karein".
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, this.onRetry, this.title = 'Masla aa gaya'});
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => _StateBody(
    mood: BilloMood.worried,
    title: title,
    message: message,
    action: onRetry == null ? null : GhostButton(label: AppStrings.retry, onPressed: onRetry, expand: false),
  );
}

/// Loading state: thinking Billo, a changing [StatusLine], skeleton rows.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.status = 'Load ho raha hai…', this.rows = 3});
  final String status;
  final int rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.lg),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: Space.sm,
      children: [
        const Billo(mood: BilloMood.thinking, size: 96),
        StatusLine(status),
        const SizedBox(height: Space.xs),
        for (var i = 0; i < rows; i++) const SkeletonCard(),
      ],
    ),
  );
}

/// A card-shaped skeleton placeholder.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key, this.height = 72});
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      height: height,
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: Radii.lgAll,
        border: Border.all(color: p.border),
      ),
      child: const Row(
        spacing: Space.sm,
        children: [
          Skeleton(width: 40, height: 40, radius: Radii.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [Skeleton(width: 160, height: 12), Skeleton(width: 100, height: 10)],
            ),
          ),
        ],
      ),
    );
  }
}

class _StateBody extends StatelessWidget {
  const _StateBody({required this.mood, required this.title, this.message, this.action});
  final BilloMood mood;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.xl, vertical: Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Billo(mood: mood, size: 120),
            const SizedBox(height: Space.sm),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headline.copyWith(color: p.text),
            ),
            if (message != null) ...[
              const SizedBox(height: Space.xxs),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: p.textSecondary),
              ),
            ],
            if (action != null) ...[const SizedBox(height: Space.md), action!],
          ],
        ).reveal(context),
      ),
    );
  }
}

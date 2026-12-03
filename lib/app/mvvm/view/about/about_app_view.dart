import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_about.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../developer/developer_view.dart';

/// Why the app exists, the plain-language disclaimer, and the developer credit.
class AboutAppView extends StatelessWidget {
  const AboutAppView({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const AboutAppView());

  static const _icons = [
    LucideIcons.building2,
    LucideIcons.globe,
    LucideIcons.hand,
    LucideIcons.calculator,
    LucideIcons.lock,
    LucideIcons.heart,
    LucideIcons.scale,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: ListView(
              padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, Space.xxxl),
              children: [
                Row(
                  children: [
                    IconDisc(
                      icon: LucideIcons.chevronLeft,
                      semanticLabel: 'Wapas',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(width: Space.sm),
                    Text('About', style: AppTextStyles.headline.copyWith(color: p.text)),
                  ],
                ),
                const SizedBox(height: Space.lg),
                StaggeredColumn(
                  spacing: Space.md,
                  children: [
                    HeroCard(
                      tilt: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  AppAbout.purposeTitle.toUpperCase(),
                                  style: AppTextStyles.micro.copyWith(color: AppColors.mint),
                                ),
                              ),
                              const Icon3D(Icon3DKind.shield, size: 52, float: true),
                            ],
                          ),
                          Text(AppStrings.appName, style: AppTextStyles.wordmark(30).copyWith(color: AppColors.white)),
                          const SizedBox(height: Space.xs),
                          Text(
                            AppAbout.purpose,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.white.withValues(alpha: 0.86),
                              height: 1.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: Space.sm),
                      child: Text('Hamara wada', style: AppTextStyles.title.copyWith(color: p.text)),
                    ),
                    for (var i = 0; i < AppAbout.points.length; i++)
                      _PointCard(point: AppAbout.points[i], icon: _icons[i % _icons.length]),
                    Text(
                      'Last updated: ${AppAbout.lastUpdated}',
                      style: AppTextStyles.caption.copyWith(color: p.textTertiary),
                    ),
                    const SizedBox(height: Space.xs),
                    DeveloperCreditCard(onTap: () => Navigator.of(context).push(DeveloperView.route())),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({required this.point, required this.icon});
  final AboutPoint point;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.primaryTint, borderRadius: Radii.smAll),
            child: Icon(icon, size: 20, color: p.primaryText),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(point.title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                const SizedBox(height: 2),
                Text(point.body, style: AppTextStyles.body.copyWith(color: p.textSecondary, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

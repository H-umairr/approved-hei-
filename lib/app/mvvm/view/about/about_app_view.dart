import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_about.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../config/app_urls.dart';
import '../../../custom_widgets/surfaces/canvas_pattern.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../services/link_service.dart';
import '../developer/developer_view.dart';

/// Why the app exists, what it gathers in one place, the plain-language
/// promise / disclaimer, and who made it.
class AboutAppView extends StatelessWidget {
  const AboutAppView({super.key});

  static Route<void> route() => MaterialPageRoute<void>(builder: (_) => const AboutAppView());

  static const _pointIcons = [
    LucideIcons.building2,
    LucideIcons.globe,
    LucideIcons.badgeCheck,
    LucideIcons.calculator,
    LucideIcons.serverOff,
    LucideIcons.lock,
    LucideIcons.scale,
  ];

  static const _sourceIcons = [
    LucideIcons.shieldCheck,
    LucideIcons.landmark,
    LucideIcons.receipt,
    LucideIcons.bookOpen,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    return Scaffold(
      backgroundColor: p.canvas,
      body: CanvasBackground(
        child: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  Space.xs,
                  gutter,
                  Space.xxxl + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  Row(
                    children: [
                      IconDisc(
                        icon: LucideIcons.chevronLeft,
                        semanticLabel: 'Wapas',
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(width: Space.sm),
                      Semantics(
                        header: true,
                        child: Text('About', style: AppTextStyles.headline.copyWith(color: p.text)),
                      ),
                    ],
                  ),
                  const SizedBox(height: Space.lg),
                  StaggeredColumn(
                    spacing: Space.md,
                    children: [
                      const _MissionCard(),
                      const _Header(label: 'In one place', title: 'Ek jagah kya milta hai'),
                      _Group(
                        children: [
                          for (var i = 0; i < AppAbout.sources.length; i++)
                            _SourceRow(source: AppAbout.sources[i], icon: _sourceIcons[i % _sourceIcons.length]),
                        ],
                      ),
                      const _Header(label: 'Our promise', title: 'Hamara wada'),
                      for (var i = 0; i < AppAbout.points.length; i++)
                        _PointCard(point: AppAbout.points[i], icon: _pointIcons[i % _pointIcons.length]),
                      const _Header(label: 'Official sources', title: 'Khud bhi check karein'),
                      const _Group(
                        children: [
                          _LinkRow(
                            key: Key('aboutDirbs'),
                            title: 'PTA DIRBS',
                            url: AppUrls.dirbs,
                            host: 'dirbs.pta.gov.pk',
                          ),
                          _LinkRow(
                            key: Key('aboutWeboc'),
                            title: 'Pakistan Customs WeBOC',
                            url: AppUrls.weboc,
                            host: 'weboc.gov.pk',
                          ),
                          _LinkRow(
                            key: Key('aboutPrivacy'),
                            title: 'Privacy policy',
                            url: AppUrls.privacyPolicy,
                            host: 'h-umairr.github.io',
                          ),
                        ],
                      ),
                      Text(
                        'Last updated: ${AppAbout.lastUpdated}',
                        style: AppTextStyles.caption.copyWith(color: p.textTertiary),
                      ),
                      const _Header(label: 'Made by', title: 'Developer'),
                      DeveloperCreditCard(onTap: () => Navigator.of(context).push(DeveloperView.route())),
                    ],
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

class _MissionCard extends StatelessWidget {
  const _MissionCard();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(Radii.xl);
    return Container(
      decoration: BoxDecoration(
        borderRadius: r,
        border: Border.all(color: p.heroBorder),
        boxShadow: [
          BoxShadow(
            color: AppColors.midnight.withValues(alpha: p.isDark ? 0.4 : 0.2),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: r,
        child: MidnightGlow(
          grid: false,
          intensity: 0.9,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(Space.lg, Space.lg, Space.lg, Space.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppAbout.missionLabel.toUpperCase(),
                            style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.2),
                          ),
                          const SizedBox(height: Space.xs),
                          Semantics(
                            header: true,
                            child: Text(
                              AppAbout.missionTitle,
                              style: AppTextStyles.title.copyWith(color: p.onHero, height: 1.25),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: Space.xs),
                    const Billo(size: 76, mood: BilloMood.happy),
                  ],
                ),
                const SizedBox(height: Space.sm),
                Text(
                  AppAbout.mission,
                  style: AppTextStyles.body.copyWith(color: Colors.white.withValues(alpha: 0.8), height: 1.55),
                ),
                const SizedBox(height: Space.md),
                Wrap(
                  spacing: Space.xs,
                  runSpacing: Space.xs,
                  children: [
                    for (final f in AppAbout.facts)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(Radii.pill),
                          border: Border.all(color: AppColors.lime.withValues(alpha: 0.45)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(LucideIcons.check, size: 13, color: AppColors.lime),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                f,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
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

class _Header extends StatelessWidget {
  const _Header({required this.label, required this.title});
  final String label;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(top: Space.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: AppTextStyles.micro.copyWith(color: p.textTertiary, letterSpacing: 1.2)),
          const SizedBox(height: 2),
          Semantics(
            header: true,
            child: Text(title, style: AppTextStyles.title.copyWith(color: p.text)),
          ),
        ],
      ),
    );
  }
}

/// Grouped rows in one card with inset hairlines.
class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: Radii.lgAll,
        border: Border.all(color: p.border),
        boxShadow: Elevation.soft(p.isDark),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, indent: 68, color: p.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _IconTile extends StatelessWidget {
  const _IconTile(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 38,
    decoration: BoxDecoration(color: AppColors.midnight, borderRadius: BorderRadius.circular(11)),
    child: Icon(icon, size: 18, color: AppColors.lime),
  );
}

class _SourceRow extends StatelessWidget {
  const _SourceRow({required this.source, required this.icon});
  final AboutSource source;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(icon),
          const SizedBox(width: Space.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(source.label, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                Text(source.title, style: AppTextStyles.body.copyWith(color: p.textSecondary)),
                const SizedBox(height: 2),
                Text(source.from, style: AppTextStyles.caption.copyWith(color: p.textTertiary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({super.key, required this.title, required this.url, required this.host});
  final String title;
  final String url;
  final String host;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: () => LinkService.open(url),
      semanticLabel: '$title, official site kholein',
      pressedScale: 0.985,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
        child: Row(
          children: [
            const _IconTile(LucideIcons.globe),
            const SizedBox(width: Space.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                  Text(host, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                ],
              ),
            ),
            Icon(LucideIcons.arrowUpRight, size: 18, color: p.textTertiary),
          ],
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
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: Radii.lgAll,
        border: Border.all(color: p.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _IconTile(icon),
          const SizedBox(width: Space.sm + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.label.toUpperCase(),
                  style: AppTextStyles.micro.copyWith(color: p.primaryText, letterSpacing: 1),
                ),
                const SizedBox(height: 2),
                Text(point.title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                const SizedBox(height: 2),
                Text(point.body, style: AppTextStyles.body.copyWith(color: p.textSecondary, height: 1.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

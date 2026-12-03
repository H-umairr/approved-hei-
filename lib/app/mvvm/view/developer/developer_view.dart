import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_about.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/animations/sonar_rings.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../../custom_widgets/surfaces/float_3d.dart';
import '../../../services/link_service.dart';

/// The developer's own page: who built the app, what he builds, and how to
/// reach him. A dark aurora hero, a floating monogram, then contact tiles.
class DeveloperView extends StatelessWidget {
  const DeveloperView({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
    transitionDuration: Motion.page,
    reverseTransitionDuration: Motion.base,
    pageBuilder: (_, _, _) => const DeveloperView(),
    transitionsBuilder: (_, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Motion.emphasized);
      return FadeTransition(
        opacity: c,
        child: ScaleTransition(scale: Tween(begin: 0.96, end: 1.0).animate(c), child: child),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: p.canvas,
        body: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: _Hero()),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(gutter, Space.xl, gutter, Space.xxxl),
                    child: StaggeredColumn(
                      spacing: Space.xl,
                      children: [
                        const _Contacts(),
                        const _Pitch(),
                        const _Craft(),
                        const _ThisApp(),
                        const _Cta(),
                        _Footer(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.xl + 8)),
      child: AuroraBackdrop(
        child: Padding(
          padding: EdgeInsets.fromLTRB(Space.md, top + Space.xs, Space.md, Space.xxl),
          child: Column(
            children: [
              Row(
                children: [
                  _GlassDisc(
                    icon: LucideIcons.chevronLeft,
                    label: 'Wapas',
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  _GlassDisc(
                    icon: LucideIcons.share2,
                    label: 'Contact copy karein',
                    onTap: () => LinkService.copy(
                      '${AppDeveloper.name}\n${AppDeveloper.email}\n${AppDeveloper.phoneDisplay}\n${AppDeveloper.linkedinUrl}',
                      what: 'Contact',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.md),
              const SonarRings(
                size: 250,
                inner: 140,
                color: AppColors.mint,
                maxAlpha: 0.28,
                child: Float3D(size: 150, gyro: true, maxTilt: 0.22, child: MonogramOrb(size: 128)),
              ),
              const SizedBox(height: Space.xs),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const PulseDot(color: AppColors.mint, size: 7),
                  const SizedBox(width: 4),
                  Text('DESIGNED & DEVELOPED BY', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
                ],
              ).reveal(context, index: 1),
              const SizedBox(height: Space.xs),
              ShimmerText(AppDeveloper.name, style: AppTextStyles.wordmark(40)).reveal(context, index: 2),
              const SizedBox(height: Space.xxs),
              Text(
                AppDeveloper.role,
                style: AppTextStyles.body.copyWith(color: Colors.white.withValues(alpha: 0.72)),
              ).reveal(context, index: 3),
              const SizedBox(height: Space.md),
              const _GlassChip(
                leading: PulseDot(color: AppColors.mint, size: 6),
                label: 'Naye projects ke liye available',
              ).pop(context, delay: const Duration(milliseconds: 420)),
            ],
          ),
        ),
      ),
    );
  }
}

class _GlassDisc extends StatelessWidget {
  const _GlassDisc({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    semanticLabel: label,
    borderRadius: BorderRadius.circular(Radii.pill),
    child: Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Icon(icon, color: Colors.white, size: 20),
    ),
  );
}

class _GlassChip extends StatelessWidget {
  const _GlassChip({required this.label, this.leading});
  final String label;
  final Widget? leading;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(Space.xs, 6, Space.sm, 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(Radii.pill),
      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ?leading,
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTextStyles.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.eyebrow, this.title);
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: Space.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(eyebrow.toUpperCase(), style: AppTextStyles.micro.copyWith(color: p.primaryText)),
          const SizedBox(height: 2),
          Text(title, style: AppTextStyles.title.copyWith(color: p.text)),
        ],
      ),
    );
  }
}

class _Contacts extends StatelessWidget {
  const _Contacts();

  @override
  Widget build(BuildContext context) {
    final tiles = [
      (DevLink.whatsapp, 'WhatsApp', AppDeveloper.phoneDisplay, AppDeveloper.whatsappUrl, AppDeveloper.phoneDisplay),
      (DevLink.email, 'Email', AppDeveloper.email, AppDeveloper.emailUrl, AppDeveloper.email),
      (
        DevLink.linkedin,
        'LinkedIn',
        '/in/${AppDeveloper.linkedinHandle}',
        AppDeveloper.linkedinUrl,
        AppDeveloper.linkedinUrl,
      ),
      (
        DevLink.instagram,
        'Instagram',
        '@${AppDeveloper.instagramHandle}',
        AppDeveloper.instagramUrl,
        AppDeveloper.instagramUrl,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Rabta', 'Seedha baat karein'),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 560 ? 4 : 2;
            final w = (c.maxWidth - Space.sm * (cols - 1)) / cols;
            return Wrap(
              spacing: Space.sm,
              runSpacing: Space.sm,
              children: [
                for (var i = 0; i < tiles.length; i++)
                  SizedBox(
                    width: w,
                    child: _ContactTile(
                      link: tiles[i].$1,
                      title: tiles[i].$2,
                      handle: tiles[i].$3,
                      url: tiles[i].$4,
                      copyText: tiles[i].$5,
                    ).pop(context, delay: Motion.stagger * (i + 2), from: 0.85),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: Space.xs),
        Text(
          'Tip: kisi bhi tile ko daba ke rakhein to copy ho jayega.',
          style: AppTextStyles.caption.copyWith(color: context.palette.textTertiary),
        ),
      ],
    );
  }
}

class _ContactTile extends StatelessWidget {
  const _ContactTile({
    required this.link,
    required this.title,
    required this.handle,
    required this.url,
    required this.copyText,
  });
  final DevLink link;
  final String title;
  final String handle;
  final String url;
  final String copyText;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: () => LinkService.open(url),
      onLongPress: () => LinkService.copy(copyText, what: title),
      semanticLabel: '$title: $handle',
      child: Container(
        padding: const EdgeInsets.all(Space.md),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: p.border),
          boxShadow: Elevation.soft(p.isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BrandBadge(link),
                const Spacer(),
                Icon(LucideIcons.arrowUpRight, size: 18, color: p.textTertiary),
              ],
            ),
            const SizedBox(height: Space.md),
            Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
            Text(
              handle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: p.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pitch extends StatelessWidget {
  const _Pitch();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      padding: const EdgeInsets.all(Space.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('“', style: AppTextStyles.wordmark(56).copyWith(color: p.primary, height: 0.8)),
          Text(AppDeveloper.pitch, style: AppTextStyles.headline.copyWith(color: p.text, height: 1.45)),
          const SizedBox(height: Space.md),
          Row(
            children: [
              const MonogramOrb(size: 30, ring: false),
              const SizedBox(width: Space.xs),
              Text(AppDeveloper.name, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
              const SizedBox(width: 6),
              Icon(LucideIcons.badgeCheck, size: 16, color: p.primary),
            ],
          ),
        ],
      ),
    );
  }
}

class _Craft extends StatelessWidget {
  const _Craft();

  static const _icons = [
    LucideIcons.smartphone,
    LucideIcons.layers,
    LucideIcons.penTool,
    LucideIcons.sparkles,
    LucideIcons.palette,
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Kaam', 'Kya banata hoon'),
        Wrap(
          spacing: Space.xs,
          runSpacing: Space.xs,
          children: [
            for (var i = 0; i < AppDeveloper.craft.length; i++)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: 10),
                decoration: BoxDecoration(color: p.primaryTint, borderRadius: BorderRadius.circular(Radii.pill)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_icons[i % _icons.length], size: 16, color: p.primaryText),
                    const SizedBox(width: 6),
                    Text(
                      AppDeveloper.craft[i],
                      style: AppTextStyles.caption.copyWith(color: p.primaryText, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ).pop(context, delay: Motion.stagger * (i + 4), from: 0.7),
          ],
        ),
      ],
    );
  }
}

class _ThisApp extends StatelessWidget {
  const _ThisApp();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const parts = [
      (LucideIcons.penTool, 'Design', 'Har screen, har icon'),
      (LucideIcons.code, 'Code', 'Flutter, iOS + Android'),
      (LucideIcons.sparkles, 'Brand', 'Naam, Billo, rang'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle('Is app ke peeche', '${AppStrings.appName} — shuru se aakhir tak'),
        Row(
          spacing: Space.sm,
          children: [
            for (final (icon, title, sub) in parts)
              Expanded(
                child: AppCard(
                  padding: const EdgeInsets.all(Space.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(gradient: p.heroGradient, borderRadius: Radii.smAll),
                        child: Icon(icon, size: 18, color: AppColors.white),
                      ),
                      const SizedBox(height: Space.sm),
                      Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                      Text(sub, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Cta extends StatelessWidget {
  const _Cta();

  @override
  Widget build(BuildContext context) => HeroCard(
    tilt: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('APNI APP BANWANI HAI?', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
        const SizedBox(height: Space.xs),
        Text('Idea aap ka,\ndesign se store tak hum.', style: AppTextStyles.title.copyWith(color: AppColors.white)),
        const SizedBox(height: Space.xs),
        Text(
          'Business app, shop app ya apna startup — bas ek message karein.',
          style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.8)),
        ),
        const SizedBox(height: Space.lg),
        PrimaryButton(
          label: 'WhatsApp par baat karein',
          icon: LucideIcons.messageCircle,
          tone: ButtonTone.light,
          onPressed: () => LinkService.open(AppDeveloper.whatsappUrl),
        ),
        const SizedBox(height: Space.xs),
        PrimaryButton(
          label: 'Email bhejein',
          icon: LucideIcons.mail,
          tone: ButtonTone.mint,
          onPressed: () => LinkService.open(AppDeveloper.emailUrl),
        ),
      ],
    ),
  );
}

class _Footer extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Made with ', style: AppTextStyles.caption.copyWith(color: p.textTertiary)),
            Icon(LucideIcons.heart, size: 13, color: p.blocked.solid),
            Text(' in Pakistan by ${AppDeveloper.name}', style: AppTextStyles.caption.copyWith(color: p.textTertiary)),
          ],
        ),
        const SizedBox(height: 4),
        Text('© 2026 ${AppDeveloper.name}', style: AppTextStyles.micro.copyWith(color: p.textDisabled)),
      ],
    );
  }
}

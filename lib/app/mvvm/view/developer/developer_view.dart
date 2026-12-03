import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_about.dart';
import '../../../config/app_colors.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/developer/developer_widgets.dart';
import '../../../services/link_service.dart';

/// The developer's page: who designed and built the app, and how to reach
/// him. A midnight hero (monogram that draws itself, name with a lime
/// signature stroke, gentle parallax), then contact rows, what he did on this
/// app, what he builds, and one clear call to action. Real details only.
class DeveloperView extends StatefulWidget {
  const DeveloperView({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
    transitionDuration: Motion.page,
    reverseTransitionDuration: Motion.base,
    pageBuilder: (_, _, _) => const DeveloperView(),
    transitionsBuilder: (_, a, _, child) {
      final c = CurvedAnimation(parent: a, curve: Motion.emphasized);
      return FadeTransition(
        opacity: c,
        child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(c), child: child),
      );
    },
  );

  @override
  State<DeveloperView> createState() => _DeveloperViewState();
}

class _DeveloperViewState extends State<DeveloperView> {
  final _scroll = ScrollController();
  final _offset = ValueNotifier<double>(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() => _offset.value = _scroll.offset);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: p.canvas,
        body: Stack(
          children: [
            CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverToBoxAdapter(child: _Hero(offset: _offset)),
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          gutter,
                          Space.xl,
                          gutter,
                          Space.xxxl + MediaQuery.paddingOf(context).bottom,
                        ),
                        child: const StaggeredColumn(
                          spacing: Space.xxl,
                          children: [_Contacts(), _ThisApp(), _Craft(), _Cta(), _Footer()],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            _TopBar(offset: _offset),
          ],
        ),
      ),
    );
  }
}

/// Back + copy discs that stay put while the hero scrolls away, gaining a
/// midnight backing once the hero is gone.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.offset});
  final ValueNotifier<double> offset;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ValueListenableBuilder<double>(
      valueListenable: offset,
      builder: (context, o, _) {
        final solid = ((o - 220) / 80).clamp(0.0, 1.0);
        return Container(
          height: top + 60,
          padding: EdgeInsets.fromLTRB(Space.md, top + Space.xs, Space.md, Space.xs),
          color: AppColors.midnight.withValues(alpha: 0.94 * solid),
          child: Row(
            children: [
              _GlassDisc(icon: LucideIcons.chevronLeft, label: 'Wapas', onTap: () => Navigator.of(context).maybePop()),
              Expanded(
                child: Opacity(
                  opacity: solid,
                  child: Text(
                    AppDeveloper.name,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headline.copyWith(color: Colors.white),
                  ),
                ),
              ),
              _GlassDisc(
                icon: LucideIcons.copy,
                label: 'Contact copy karein',
                onTap: () => LinkService.copy(AppDeveloper.vcardText, what: 'Contact'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.offset});
  final ValueNotifier<double> offset;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final reduced = Motion.reduced(context);
    final width = MediaQuery.sizeOf(context).width;
    final nameSize = width < 360 ? 34.0 : 40.0;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(Radii.xl + 8)),
      child: ValueListenableBuilder<double>(
        valueListenable: offset,
        builder: (context, o, child) {
          final y = reduced ? 0.0 : math.max(0.0, o);
          return MidnightGlow(
            shift: y * 0.5,
            child: Opacity(
              opacity: (1 - y / 320).clamp(0.0, 1.0),
              child: Transform.translate(offset: Offset(0, y * 0.35), child: child),
            ),
          );
        },
        child: Padding(
          padding: EdgeInsets.fromLTRB(Space.lg, top + 60 + Space.md, Space.lg, Space.xxl + Space.xs),
          child: Column(
            children: [
              const DeveloperAvatar(size: 92),
              const SizedBox(height: Space.xl),
              Text(
                AppDeveloper.credit.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.6),
              ).reveal(context, index: 2),
              const SizedBox(height: Space.xs),
              Semantics(
                header: true,
                child: Text(
                  AppDeveloper.name,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.wordmark(nameSize).copyWith(color: Colors.white),
                ),
              ).reveal(context, index: 3),
              SignatureStroke(width: nameSize * 4.6),
              const SizedBox(height: Space.sm),
              Text(
                AppDeveloper.role,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(color: AppColors.midnightHint),
              ).reveal(context, index: 5),
              const SizedBox(height: Space.lg),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Text(
                  AppDeveloper.pitch,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.body.copyWith(color: Colors.white.withValues(alpha: 0.86), height: 1.55),
                ),
              ).reveal(context, index: 6),
              const SizedBox(height: Space.lg),
              const _AvailableChip().reveal(context, index: 7),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvailableChip extends StatelessWidget {
  const _AvailableChip();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(Space.sm, 7, Space.sm + 2, 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.06),
      borderRadius: BorderRadius.circular(Radii.pill),
      border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const PulseDot(color: AppColors.lime, size: 6),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Naye projects ke liye available',
            style: AppTextStyles.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _GlassDisc extends StatelessWidget {
  const _GlassDisc({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: label,
    excludeFromSemantics: true,
    child: Pressable(
      onTap: onTap,
      semanticLabel: label,
      pressedScale: 0.9,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Icon(icon, color: Colors.white, size: 19),
      ),
    ),
  );
}

/// English label + Roman Urdu line, the section header used on this page.
class _Section extends StatelessWidget {
  const _Section({required this.label, required this.title, required this.child});
  final String label;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label.toUpperCase(), style: AppTextStyles.micro.copyWith(color: p.textTertiary, letterSpacing: 1.2)),
        const SizedBox(height: 4),
        Semantics(
          header: true,
          child: Text(title, style: AppTextStyles.title.copyWith(color: p.text)),
        ),
        const SizedBox(height: Space.md),
        child,
      ],
    );
  }
}

class _Contacts extends StatelessWidget {
  const _Contacts();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _Section(
      label: 'Contact',
      title: 'Seedha baat karein',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: Radii.lgAll,
              border: Border.all(color: p.border),
              boxShadow: Elevation.soft(p.isDark),
            ),
            child: Column(
              children: [
                for (var i = 0; i < DevLink.values.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, indent: 72, color: p.divider),
                  _ContactRow(DevLink.values[i], key: Key('dev_${DevLink.values[i].name}')),
                ],
              ],
            ),
          ),
          const SizedBox(height: Space.xs),
          Text(
            'Daba ke rakhein to number, email ya link copy ho jayega.',
            style: AppTextStyles.caption.copyWith(color: p.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow(this.link, {super.key});
  final DevLink link;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: () => LinkService.open(link.url),
      onLongPress: () => LinkService.copy(link.copyText, what: link.title),
      semanticLabel: '${link.title}: ${link.handle}',
      pressedScale: 0.985,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.midnight,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white.withValues(alpha: p.isDark ? 0.08 : 0)),
              ),
              child: DevGlyph(link, size: 20),
            ),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(link.title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                  Text(
                    link.handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(color: p.textSecondary),
                  ),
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

class _ThisApp extends StatelessWidget {
  const _ThisApp();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _Section(
      label: 'This app',
      title: '${AppStrings.appName} — shuru se aakhir tak',
      child: LayoutBuilder(
        builder: (context, c) {
          final narrow = c.maxWidth / MediaQuery.textScalerOf(context).scale(1) < 340;
          final cards = [
            for (var i = 0; i < AppDeveloper.thisApp.length; i++)
              Container(
                padding: const EdgeInsets.all(Space.md),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: Radii.lgAll,
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '0${i + 1}',
                      style: AppTextStyles.moneySm.copyWith(color: p.primaryText, fontSize: 15, height: 1),
                    ),
                    const SizedBox(height: Space.md),
                    Text(AppDeveloper.thisApp[i].$1, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                    const SizedBox(height: 2),
                    Text(
                      AppDeveloper.thisApp[i].$2,
                      style: AppTextStyles.caption.copyWith(color: p.textSecondary, height: 1.35),
                    ),
                  ],
                ),
              ),
          ];
          if (narrow) {
            return Column(spacing: Space.sm, crossAxisAlignment: CrossAxisAlignment.stretch, children: cards);
          }
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: Space.sm,
              children: [for (final card in cards) Expanded(child: card)],
            ),
          );
        },
      ),
    );
  }
}

class _Craft extends StatelessWidget {
  const _Craft();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return _Section(
      label: 'What I build',
      title: 'Kya banata hoon',
      child: Wrap(
        spacing: Space.xs,
        runSpacing: Space.xs,
        children: [
          for (final item in AppDeveloper.craft)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 9),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: p.borderStrong),
              ),
              child: Text(
                item,
                style: AppTextStyles.caption.copyWith(color: p.text, fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _Cta extends StatelessWidget {
  const _Cta();

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(Radii.xl);
    return ClipRRect(
      borderRadius: r,
      child: MidnightGlow(
        grid: false,
        child: Padding(
          padding: const EdgeInsets.all(Space.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'NEED AN APP LIKE THIS?',
                style: AppTextStyles.micro.copyWith(color: AppColors.lime, letterSpacing: 1.4),
              ),
              const SizedBox(height: Space.sm),
              Text("Let's build it.", style: AppTextStyles.wordmark(30).copyWith(color: Colors.white)),
              const SizedBox(height: Space.xs),
              Text(
                'Business, dukaan ya startup — idea aap ka, design se store tak kaam mera. Ek message kafi hai.',
                style: AppTextStyles.body.copyWith(color: Colors.white.withValues(alpha: 0.78), height: 1.5),
              ),
              const SizedBox(height: Space.xl),
              PrimaryButton(
                key: const Key('devCtaWhatsapp'),
                label: 'WhatsApp par baat karein',
                icon: LucideIcons.messageCircle,
                tone: ButtonTone.primary,
                onPressed: () => LinkService.open(AppDeveloper.whatsappUrl),
              ),
              const SizedBox(height: Space.sm),
              Pressable(
                key: const Key('devCtaEmail'),
                onTap: () => LinkService.open(AppDeveloper.emailUrl),
                semanticLabel: 'Email bhejein',
                borderRadius: BorderRadius.circular(Radii.lg),
                child: Container(
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(Radii.lg),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: Space.lg),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.mail, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Email bhejein',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.label.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      children: [
        const DeveloperAvatar(size: 34, animate: false),
        const SizedBox(height: Space.sm),
        Text(
          '${AppDeveloper.credit} ${AppDeveloper.name}',
          textAlign: TextAlign.center,
          style: AppTextStyles.caption.copyWith(color: p.textSecondary, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 2),
        Text(
          'Made in Pakistan · © 2026',
          textAlign: TextAlign.center,
          style: AppTextStyles.micro.copyWith(color: p.textTertiary),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart' show AppRoutes;
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../model/news_item.dart';
import '../../view_model/news/news_time.dart';
import '../../view_model/news/news_view_model.dart';

/// News tab (spec §5.8): headline, source, time and thumbnail only; tap opens
/// the publisher's page in the in-app browser.
class NewsView extends ConsumerWidget {
  const NewsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final s = ref.watch(newsViewModelProvider);
    final vm = ref.read(newsViewModelProvider.notifier);
    final visible = s.visible;
    final updated = s.fetchedAt == null ? null : romanRelativeTime(s.fetchedAt!);

    Widget state(Widget child) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: Space.xl),
        child: child,
      ),
    );

    final List<Widget> body;
    if (s.loading) {
      body = [const _Skeletons()];
    } else if (s.noSources) {
      body = [
        state(
          EmptyView(
            title: 'Sab sources band hain',
            message: 'Settings mein koi news source on karein.',
            actionLabel: 'Settings kholein',
            icon: LucideIcons.settings2,
            onAction: () => GoRouter.maybeOf(context)?.push(AppRoutes.settings),
          ),
        ),
      ];
    } else if (s.items.isEmpty && s.failure != null) {
      body = [
        state(ErrorView(title: 'Khabrein nahi aayin', message: newsFailureMessage(s.failure!), onRetry: vm.retry)),
      ];
    } else if (visible.isEmpty) {
      body = [
        state(
          EmptyView(
            title: 'Abhi koi khabar nahi',
            message: 'Thori der baad neeche kheench kar refresh karein.',
            actionLabel: 'Refresh karein',
            icon: LucideIcons.refreshCw,
            onAction: vm.refresh,
          ),
        ),
      ];
    } else {
      body = [
        SliverList.separated(
          itemCount: visible.length,
          separatorBuilder: (_, _) => const SizedBox(height: Space.sm),
          itemBuilder: (context, i) {
            final item = visible[i];
            final card = i == 0
                ? _FeaturedCard(item: item, onTap: () => vm.open(item))
                : _HeadlineCard(item: item, onTap: () => vm.open(item));
            return KeyedSubtree(
              key: ValueKey(item.id),
              child: card.reveal(context, index: i.clamp(0, 8)),
            );
          },
        ),
      ];
    }

    return AppSliverPage(
      title: 'News',
      subtitle: s.stale && updated != null
          ? 'Purani khabrein · $updated'
          : updated != null
          ? 'Mobile, PTA aur tax · updated $updated'
          : 'Mobile, PTA aur tax ki taaza khabrein',
      showBack: false,
      onRefresh: vm.refresh,
      actions: [
        AnimatedSwitcher(
          duration: Motion.fast,
          transitionBuilder: (c, a) => ScaleTransition(
            scale: a,
            child: FadeTransition(opacity: a, child: c),
          ),
          child: s.refreshing || (s.loading && s.items.isEmpty)
              ? Semantics(
                  key: const ValueKey('pulse'),
                  label: 'Refresh ho raha hai',
                  child: PulseDot(color: p.isDark ? p.primary : p.primaryText, size: 7),
                )
              : const SizedBox(key: ValueKey('idle')),
        ),
        if (s.stale) const _StaleBadge(),
      ],
      bottom: s.sources.length > 1 ? _SourceChips(state: s, onSelect: vm.select) : null,
      slivers: body,
    );
  }
}

class _StaleBadge extends StatelessWidget {
  const _StaleBadge();

  @override
  Widget build(BuildContext context) {
    final t = context.palette.taxDue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: t.tint, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.wifiOff, size: 13, color: t.text),
          const SizedBox(width: 5),
          Text('Offline', style: AppTextStyles.micro.copyWith(color: t.text)),
        ],
      ),
    ).pop(context);
  }
}

class _SourceChips extends StatelessWidget {
  const _SourceChips({required this.state, required this.onSelect});
  final NewsState state;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final chips = <(String?, String)>[(null, 'All'), for (final f in state.sources) (f.id, f.name)];
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(vertical: 2),
        itemCount: chips.length,
        separatorBuilder: (_, _) => const SizedBox(width: Space.xs),
        itemBuilder: (context, i) {
          final (id, label) = chips[i];
          return KeyedSubtree(
            key: ValueKey('chip-${id ?? 'all'}'),
            child: _Chip(
              label: label,
              selected: state.selectedFeedId == id,
              onTap: () => onSelect(id),
            ).pop(context, delay: Motion.stagger * i.clamp(0, 8)),
          );
        },
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      selected: selected,
      semanticLabel: label,
      borderRadius: BorderRadius.circular(Radii.pill),
      child: AnimatedContainer(
        duration: Motion.reduced(context) ? Duration.zero : Motion.base,
        curve: Motion.standard,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.inverse : p.surface,
          borderRadius: BorderRadius.circular(Radii.pill),
          border: Border.all(color: selected ? p.inverse : p.border),
          boxShadow: selected
              ? [BoxShadow(color: p.inverse.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))]
              : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          style: AppTextStyles.caption.copyWith(color: selected ? p.onInverse : p.text, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

/// First headline: a big image card.
class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.item, required this.onTap});
  final NewsItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = BorderRadius.circular(Radii.xl);
    return Pressable(
      onTap: onTap,
      borderRadius: r,
      pressedScale: 0.985,
      semanticLabel: '${item.title}, ${item.source}, ${romanRelativeTime(item.publishedAt)}',
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: r,
          border: Border.all(color: p.border),
          boxShadow: Elevation.floating(p.isDark),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(6),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.xl - 6),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _Thumb(url: item.imageUrl, iconSize: 72),
                      // Soft shade at the bottom so the source pill always reads.
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment(0, 0.2),
                            end: Alignment.bottomCenter,
                            colors: [Color(0x00111114), Color(0x66111114)],
                          ),
                        ),
                      ),
                      Positioned(left: 10, bottom: 10, child: _SourcePill(source: item.source)),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.title.copyWith(color: p.text, fontSize: 19, height: 1.25),
                  ),
                  const SizedBox(height: Space.xs),
                  _Meta(item: item),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeadlineCard extends StatelessWidget {
  const _HeadlineCard({required this.item, required this.onTap});
  final NewsItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Pressable(
      onTap: onTap,
      borderRadius: Radii.lgAll,
      semanticLabel: '${item.title}, ${item.source}, ${romanRelativeTime(item.publishedAt)}',
      child: Container(
        padding: const EdgeInsets.all(Space.sm),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: p.border),
          boxShadow: Elevation.soft(p.isDark),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.source.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.micro.copyWith(color: p.primaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: p.text, height: 1.35),
                  ),
                  const SizedBox(height: 6),
                  _Meta(item: item, showSource: false),
                ],
              ),
            ),
            const SizedBox(width: Space.sm),
            ClipRRect(
              borderRadius: Radii.mdAll,
              child: SizedBox(width: 96, height: 80, child: _Thumb(url: item.imageUrl, iconSize: 40)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.item, this.showSource = true});
  final NewsItem item;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final style = AppTextStyles.caption.copyWith(color: p.textTertiary);
    return Row(
      children: [
        Icon(LucideIcons.clock, size: 13, color: p.textTertiary),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            showSource
                ? '${item.source} · ${romanRelativeTime(item.publishedAt)}'
                : romanRelativeTime(item.publishedAt),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        const SizedBox(width: 6),
        Icon(LucideIcons.externalLink, size: 13, color: p.textTertiary),
      ],
    );
  }
}

class _SourcePill extends StatelessWidget {
  const _SourcePill({required this.source});
  final String source;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(Radii.pill),
    ),
    child: Text(source, style: AppTextStyles.micro.copyWith(color: AppColors.midnight)),
  );
}

/// Publisher thumbnail, or a shaded neutral placeholder with a 3D newspaper.
class _Thumb extends StatelessWidget {
  const _Thumb({required this.url, required this.iconSize});
  final String? url;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = _Placeholder(iconSize: iconSize);
    if (url == null) return placeholder;
    return Image.network(
      url!,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      cacheWidth: 720,
      frameBuilder: (context, child, frame, sync) {
        if (sync || Motion.reduced(context)) return frame == null ? placeholder : child;
        return Stack(
          fit: StackFit.expand,
          children: [
            placeholder,
            AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: Motion.base, child: child),
          ],
        );
      },
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.iconSize});
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.surfaceMuted, p.fill, Color.lerp(p.fill, p.primary, p.isDark ? 0.08 : 0.18)!],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            right: -iconSize * 0.4,
            top: -iconSize * 0.4,
            child: Container(
              width: iconSize * 1.6,
              height: iconSize * 1.6,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.white.withValues(alpha: p.isDark ? 0.04 : 0.45),
              ),
            ),
          ),
          Center(child: Icon3D(Icon3DKind.news, size: iconSize)),
        ],
      ),
    );
  }
}

class _Skeletons extends StatelessWidget {
  const _Skeletons();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return SliverList.list(
      children: [
        Semantics(
          label: 'Khabrein load ho rahi hain',
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(Radii.xl),
              border: Border.all(color: p.border),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Skeleton(radius: Radii.xl - 6),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(10, 14, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Skeleton(height: 18),
                      Skeleton(width: 220, height: 18),
                      Skeleton(width: 120, height: 11),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        for (var i = 0; i < 4; i++) ...[const SizedBox(height: Space.sm), const SkeletonCard(height: 104)],
      ],
    );
  }
}

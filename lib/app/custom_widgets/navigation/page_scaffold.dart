import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../buttons/app_buttons.dart';
import '../buttons/pressable.dart';
import '../surfaces/canvas_pattern.dart';
import 'app_navigation.dart';

/// Height of the compact, pinned bar below the status bar.
const double kPageBarHeight = 56;

bool _canPop(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null) return router.canPop();
  return Navigator.maybeOf(context)?.canPop() ?? false;
}

void _goBack(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    Navigator.maybeOf(context)?.maybePop();
  } else if (router.canPop()) {
    router.pop();
  } else {
    router.go(AppRoutes.home);
  }
}

/// Horizontal padding that applies the page gutter and centres content at
/// [Space.contentMaxWidth] on wide screens.
double pageInset(BuildContext context, double width) =>
    Space.gutter(context) + math.max(0, (width - Space.contentMaxWidth) / 2);

/// The compact bar shared by [AppSliverPage] and [PageScaffold]: back disc,
/// centred title, actions — and, once content scrolls under it, a frosted
/// canvas with a hairline. [scrolled] drives the frost (0..1), [titleShown]
/// the compact title (0..1).
class _PageBar extends StatelessWidget {
  const _PageBar({
    required this.title,
    required this.back,
    required this.backIcon,
    required this.onBack,
    required this.actions,
    required this.scrolled,
    required this.titleShown,
    required this.inset,
    this.hairline = true,
  });

  final String title;
  final bool back;
  final IconData backIcon;
  final VoidCallback? onBack;
  final List<Widget> actions;
  final double scrolled;
  final double titleShown;
  final double inset;
  final bool hairline;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final top = MediaQuery.viewPaddingOf(context).top;
    final bar = SizedBox(
      height: top + kPageBarHeight,
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset - Space.xxs, top, inset - Space.xxs, 0),
        child: NavigationToolbar(
          middleSpacing: Space.sm,
          leading: back
              ? IconDisc(icon: backIcon, size: 40, semanticLabel: 'Wapas', onTap: onBack ?? () => _goBack(context))
              : null,
          middle: titleShown <= 0
              ? null
              : Opacity(
                  opacity: titleShown.clamp(0.0, 1.0),
                  child: Transform.translate(
                    offset: Offset(0, 6 * (1 - titleShown.clamp(0.0, 1.0))),
                    child: Semantics(
                      header: true,
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headline.copyWith(color: p.text),
                      ),
                    ),
                  ),
                ),
          trailing: actions.isEmpty ? null : Row(mainAxisSize: MainAxisSize.min, spacing: Space.xs, children: actions),
        ),
      ),
    );
    final frost = scrolled.clamp(0.0, 1.0);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Stack(
        children: [
          if (frost > 0)
            Positioned.fill(
              child: ClipRect(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24 * frost, sigmaY: 24 * frost),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.canvas.withValues(alpha: 0.82 * frost + 0.0),
                      border: hairline
                          ? Border(
                              bottom: BorderSide(color: p.border.withValues(alpha: frost), width: 0.6),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          bar,
        ],
      ),
    );
  }
}

/// A full page whose header never scrolls away (spec: "appbar waise hi rahe,
/// neeche se data scroll ho"). An iOS-style large title sits under a pinned
/// compact bar; as content scrolls the large title slides under the bar, the
/// compact title fades in and the bar frosts over with a hairline.
///
/// * [slivers] — the page content. Wrapped in the page gutter and centred at
///   [Space.contentMaxWidth] unless [padded] is false.
/// * [showBack] — a back disc, shown only when the route can actually pop.
/// * [actions] — trailing discs in the bar (e.g. settings, share).
/// * [onRefresh] — adds a Cupertino pull-to-refresh under the bar.
/// * [bottom] — a strip (search field, filter chips) that scrolls up with the
///   title and then pins under the bar.
/// * [largeTitle] — replaces the large title text (e.g. the Home wordmark);
///   the compact bar still shows [title].
///
/// Bottom padding clears the floating nav pill on tab roots and the home
/// indicator on pushed pages.
class AppSliverPage extends StatefulWidget {
  const AppSliverPage({
    super.key,
    required this.title,
    this.subtitle,
    this.showBack = true,
    this.actions = const [],
    required this.slivers,
    this.onRefresh,
    this.bottom,
    this.largeTitle,
    this.controller,
    this.padded = true,
    this.backIcon = LucideIcons.chevronLeft,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final bool showBack;
  final List<Widget> actions;
  final List<Widget> slivers;
  final Future<void> Function()? onRefresh;
  final Widget? bottom;
  final Widget? largeTitle;
  final ScrollController? controller;
  final bool padded;
  final IconData backIcon;
  final VoidCallback? onBack;

  @override
  State<AppSliverPage> createState() => _AppSliverPageState();
}

class _AppSliverPageState extends State<AppSliverPage> {
  final _offset = ValueNotifier<double>(0);

  @override
  void dispose() {
    _offset.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) _offset.value = n.metrics.pixels;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final back = widget.showBack && _canPop(context);
    final scaler = MediaQuery.textScalerOf(context);
    // Rough height of the large title block — only used to time the fades.
    final largeH =
        scaler.scale(30) * 1.2 + (widget.subtitle != null ? scaler.scale(14) * 1.45 + 2 : 0) + Space.xs + Space.md;

    return Scaffold(
      backgroundColor: p.canvas,
      body: CanvasBackground(
        child: LayoutBuilder(
          builder: (context, c) {
            final inset = pageInset(context, c.maxWidth);
            final bottomPad = _canPop(context)
                ? MediaQuery.viewPaddingOf(context).bottom + Space.xl
                : navBarClearance(context) + Space.md;

            final bar = PinnedHeaderSliver(
              child: ValueListenableBuilder<double>(
                valueListenable: _offset,
                builder: (_, o, _) => _PageBar(
                  title: widget.title,
                  back: back,
                  backIcon: widget.backIcon,
                  onBack: widget.onBack,
                  actions: widget.actions,
                  inset: inset,
                  hairline: widget.bottom == null,
                  scrolled: o / 14,
                  titleShown: (o - largeH * 0.55) / (largeH * 0.45),
                ),
              ),
            );

            final large = SliverToBoxAdapter(
              child: ValueListenableBuilder<double>(
                valueListenable: _offset,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(inset, Space.xxs, inset, Space.md),
                  child: widget.largeTitle ?? _LargeTitle(title: widget.title, subtitle: widget.subtitle),
                ),
                builder: (context, o, child) {
                  if (Motion.reduced(context)) return child!;
                  // Fades as it slides under the bar; stretches a touch on overscroll.
                  final fade = (1 - (o / (largeH * 0.8))).clamp(0.0, 1.0);
                  final stretch = o < 0 ? 1 + math.min(-o, 160) / 1600 : 1.0;
                  return Opacity(
                    opacity: fade,
                    child: Transform.scale(scale: stretch, alignment: Alignment.centerLeft, child: child),
                  );
                },
              ),
            );

            final bottom = widget.bottom;
            return NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              child: CustomScrollView(
                controller: widget.controller,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  bar,
                  if (widget.onRefresh != null) CupertinoSliverRefreshControl(onRefresh: widget.onRefresh),
                  large,
                  if (bottom != null)
                    PinnedHeaderSliver(
                      child: ValueListenableBuilder<double>(
                        valueListenable: _offset,
                        child: Padding(padding: EdgeInsets.fromLTRB(inset, 0, inset, Space.sm), child: bottom),
                        builder: (_, o, child) => _Frost(amount: (o - largeH + 4) / 10, child: child!),
                      ),
                    ),
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      widget.padded ? inset : 0,
                      Space.xxs,
                      widget.padded ? inset : 0,
                      bottomPad,
                    ),
                    sliver: SliverMainAxisGroup(slivers: widget.slivers),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Large page title (+ optional subtitle) used at the top of [AppSliverPage].
class _LargeTitle extends StatelessWidget {
  const _LargeTitle({required this.title, this.subtitle});
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.display.copyWith(color: p.text, fontSize: 30, height: 1.2),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(color: p.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Frosted canvas behind a pinned strip once content runs under it.
class _Frost extends StatelessWidget {
  const _Frost({required this.amount, required this.child});
  final double amount;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final a = amount.clamp(0.0, 1.0);
    if (a <= 0) return child;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24 * a, sigmaY: 24 * a),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: p.canvas.withValues(alpha: 0.82 * a),
            border: Border(
              bottom: BorderSide(color: p.border.withValues(alpha: a), width: 0.6),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Pushed detail page with a fixed compact bar (back disc, centred title,
/// optional trailing action) over a width-capped body. The bar never
/// scrolls; a hairline appears once the body scrolls under it. Prefer
/// [AppSliverPage] for new pages that are a single scroll view.
class PageScaffold extends StatefulWidget {
  const PageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.trailing,
    this.backIcon = LucideIcons.chevronLeft,
  });

  final String title;
  final Widget body;
  final Widget? trailing;
  final IconData backIcon;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold> {
  bool _scrolled = false;

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final s = n.metrics.pixels > 2;
    if (s != _scrolled) setState(() => _scrolled = s);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: CanvasBackground(
        child: LayoutBuilder(
          builder: (context, c) {
            final extra = math.max(0.0, (c.maxWidth - Space.contentMaxWidth) / 2);
            return Column(
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(end: _scrolled ? 1 : 0),
                  duration: Motion.fast,
                  builder: (_, v, _) => _PageBar(
                    title: widget.title,
                    back: true,
                    backIcon: widget.backIcon,
                    onBack: null,
                    actions: [?widget.trailing],
                    inset: Space.md + extra,
                    scrolled: v,
                    titleShown: 1,
                  ),
                ),
                Expanded(
                  child: NotificationListener<ScrollNotification>(
                    onNotification: _onScroll,
                    child: MediaQuery.removePadding(
                      context: context,
                      removeTop: true,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
                          child: widget.body,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Small uppercase label above a group of rows.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xxs, Space.lg, Space.xxs, Space.xs),
    child: Text(text.toUpperCase(), style: AppTextStyles.micro.copyWith(color: context.palette.textTertiary)),
  );
}

/// Rounded card holding rows split by hairlines.
class RowGroup extends StatelessWidget {
  const RowGroup({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: Radii.lgAll,
        border: Border.all(color: p.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) Divider(height: 1, thickness: 1, indent: 56, color: p.divider),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// One settings/guide row: leading icon tile, title, optional subtitle and trailing.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    // Brand rows: olive (dark: lime) glyph on a quiet lime well.
    final tint = iconColor ?? p.primaryText;
    final well = iconColor == null ? p.primaryTint : tint.withValues(alpha: 0.12);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: well, borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, size: 17, color: tint),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                if (subtitle != null) Text(subtitle!, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
              ],
            ),
          ),
          if (trailing != null)
            trailing!
          else if (onTap != null)
            Icon(LucideIcons.chevronRight, size: 18, color: p.textTertiary),
        ],
      ),
    );
    if (onTap == null) return Semantics(container: true, child: row);
    return Pressable(
      onTap: onTap,
      semanticLabel: title,
      pressedScale: 0.985,
      borderRadius: BorderRadius.zero,
      child: row,
    );
  }
}

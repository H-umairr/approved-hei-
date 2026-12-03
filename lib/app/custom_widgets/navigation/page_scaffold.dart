import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_colors.dart';
import '../../config/app_routes.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../buttons/app_buttons.dart';

/// Pushed detail page: back disc, title, optional trailing action, and a
/// width-capped body on the canvas colour.
class PageScaffold extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final p = context.palette;
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.xs),
                  child: Row(
                    children: [
                      IconDisc(
                        icon: backIcon,
                        semanticLabel: 'Wapas',
                        onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
                      ),
                      const SizedBox(width: Space.sm),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headline.copyWith(color: p.text),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            ),
          ),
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
    final tint = iconColor ?? p.primary;
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.sm, vertical: Space.sm),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: tint.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(9)),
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
    return Material(
      type: MaterialType.transparency,
      child: InkWell(onTap: onTap, child: row),
    );
  }
}

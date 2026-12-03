import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_colors.dart';
import '../../config/app_text_styles.dart';
import '../../config/app_tokens.dart';
import '../animations/app_animations.dart';
import '../animations/sonar_rings.dart';
import '../buttons/pressable.dart';

@immutable
class NavSpec {
  const NavSpec({required this.icon, required this.label, this.badge = false});
  final IconData icon;
  final String label;

  /// Small cobalt dot (History after a batch finishes).
  final bool badge;
}

/// Space a tab's scroll content needs so its last item clears the floating pill.
double navBarClearance(BuildContext context) => MediaQuery.viewPaddingOf(context).bottom + 96;

/// Floating pill (ported from AntiBott): two discs each side of the cobalt
/// Scan disc. One ink disc slides between tabs like liquid (spec §7.3 item 1);
/// the Scan disc breathes sonar rings when [scanBreathing] (item 2).
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.index,
    required this.onChanged,
    required this.onScan,
    this.scanBreathing = false,
  });

  /// Exactly four: two left, two right of Scan.
  final List<NavSpec> items;
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onScan;
  final bool scanBreathing;

  static const double item = 48;
  static const double scan = 58;
  static const double pad = 6;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, inset > 0 ? inset : Space.md),
      child: LayoutBuilder(
        builder: (context, c) {
          const fixed = item * 4 + scan + pad * 2 + 2;
          final gap = ((c.maxWidth - fixed) / 4).clamp(2.0, 16.0);
          // Left edge of each tab disc inside the row.
          final lefts = [0.0, item + gap, item * 2 + gap * 3 + scan, item * 3 + gap * 4 + scan];
          Widget disc(int i) => _NavDisc(spec: items[i], selected: index == i, onTap: () => onChanged(i));
          return Center(
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.surfaceRaised,
                borderRadius: BorderRadius.circular(Radii.pill),
                border: Border.all(color: p.isDark ? p.border : p.primary.withValues(alpha: 0.22)),
                boxShadow: [
                  ...Elevation.floating(p.isDark),
                  BoxShadow(
                    color: p.primary.withValues(alpha: p.isDark ? 0.08 : 0.12),
                    blurRadius: 18,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.all(pad),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.centerLeft,
                  children: [
                    _LiquidIndicator(left: lefts[index.clamp(0, 3)], color: p.inverse),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        disc(0),
                        SizedBox(width: gap),
                        disc(1),
                        SizedBox(width: gap),
                        ScanDisc(onTap: onScan, size: scan, breathing: scanBreathing),
                        SizedBox(width: gap),
                        disc(2),
                        SizedBox(width: gap),
                        disc(3),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// The single ink disc under the selected tab. Slides with a spring and
/// stretches 12 % sideways mid-flight, then settles.
class _LiquidIndicator extends StatefulWidget {
  const _LiquidIndicator({required this.left, required this.color});
  final double left;
  final Color color;

  @override
  State<_LiquidIndicator> createState() => _LiquidIndicatorState();
}

class _LiquidIndicatorState extends State<_LiquidIndicator> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 520))
    ..value = 1;
  late double _from = widget.left;
  late double _to = widget.left;

  double get _x => _from + (_to - _from) * Motion.spring.transform(_c.value);

  @override
  void didUpdateWidget(_LiquidIndicator old) {
    super.didUpdateWidget(old);
    if (widget.left != _to) {
      _from = _x;
      _to = widget.left;
      if (Motion.reduced(context)) {
        _from = _to;
        _c.value = 1;
      } else {
        _c.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (_, _) {
      final t = _c.value;
      final stretch = 1 + 0.12 * math.sin(math.pi * t);
      final w = AppNavBar.item * stretch;
      final x = _x - (w - AppNavBar.item) / 2;
      return Transform.translate(
        offset: Offset(x, 0),
        child: Container(
          width: w,
          height: AppNavBar.item,
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(Radii.pill),
            boxShadow: [
              BoxShadow(color: widget.color.withValues(alpha: 0.18), blurRadius: 10, offset: const Offset(0, 3)),
            ],
          ),
        ),
      );
    },
  );
}

class _NavDisc extends StatelessWidget {
  const _NavDisc({required this.spec, required this.selected, required this.onTap});
  final NavSpec spec;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: spec.label,
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        selected: selected,
        semanticLabel: spec.badge ? '${spec.label}, naya' : spec.label,
        pressedScale: 0.88,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: SizedBox.square(
          dimension: AppNavBar.item,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: selected ? p.onInverse : p.textTertiary),
                duration: Motion.base,
                builder: (_, c, _) => AnimatedScale(
                  scale: selected ? 1.0 : 0.94,
                  duration: Motion.base,
                  curve: Motion.spring,
                  child: Icon(spec.icon, size: 22, color: c),
                ),
              ),
              if (spec.badge)
                Positioned(
                  right: 7,
                  top: 7,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: p.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.surfaceRaised, width: 2),
                    ),
                  ).pop(context),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The cobalt Scan disc. With [breathing], two hairline rings swell out of it.
class ScanDisc extends StatelessWidget {
  const ScanDisc({super.key, required this.onTap, this.size = 58, this.breathing = false});
  final VoidCallback onTap;
  final double size;
  final bool breathing;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final disc = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.primaryLight, p.primary, p.primaryDeep],
        ),
        boxShadow: [BoxShadow(color: p.primary.withValues(alpha: 0.34), blurRadius: 12, offset: const Offset(0, 3))],
      ),
      child: Icon(LucideIcons.scanLine, size: 25, color: p.onPrimary),
    );
    return Tooltip(
      message: 'Scan karein',
      excludeFromSemantics: true,
      child: Pressable(
        onTap: onTap,
        semanticLabel: 'IMEI scan karein',
        pressedScale: 0.9,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: SizedBox.square(
          dimension: size,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              if (breathing)
                Positioned(
                  left: -size * 0.35,
                  top: -size * 0.35,
                  child: IgnorePointer(
                    child: SonarRings(size: size * 1.7, inner: size, color: p.primary, rings: 2, maxAlpha: 0.35),
                  ),
                ),
              disc,
            ],
          ),
        ),
      ),
    );
  }
}

/// Tablets (≥ 640 px): icon rail with the Scan disc on top.
class AppRail extends StatelessWidget {
  const AppRail({super.key, required this.items, required this.index, required this.onChanged, required this.onScan});
  final List<NavSpec> items;
  final int index;
  final ValueChanged<int> onChanged;
  final VoidCallback onScan;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: 84,
      decoration: BoxDecoration(
        color: p.surfaceMuted,
        border: Border(right: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        right: false,
        child: SingleChildScrollView(
          child: Column(
            children: [
              const SizedBox(height: Space.lg),
              Text('A?', style: AppTextStyles.wordmark(22).copyWith(color: p.primary)),
              const SizedBox(height: Space.xl),
              ScanDisc(onTap: onScan, size: 52),
              const SizedBox(height: Space.xl),
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.sm),
                  child: Column(
                    children: [
                      AnimatedContainer(
                        duration: Motion.base,
                        curve: Motion.spring,
                        decoration: BoxDecoration(
                          color: index == i ? p.inverse : p.inverse.withValues(alpha: 0),
                          shape: BoxShape.circle,
                        ),
                        child: _NavDisc(spec: items[i], selected: index == i, onTap: () => onChanged(i)),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[i].label,
                        style: AppTextStyles.caption.copyWith(
                          color: index == i ? p.text : p.textTertiary,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

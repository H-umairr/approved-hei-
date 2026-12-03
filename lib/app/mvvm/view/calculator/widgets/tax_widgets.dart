import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../config/app_colors.dart';
import '../../../../config/app_formatters.dart';
import '../../../../config/app_text_styles.dart';
import '../../../../config/app_tokens.dart';
import '../../../../repository/apis/fx_api.dart';
import '../../../model/tax.dart';

/// Display order and colour of each breakdown line.
abstract final class TaxColors {
  static const order = [TaxLine.regulatoryDuty, TaxLine.salesTax, TaxLine.customsDuty, TaxLine.incomeTax, TaxLine.levy];

  static Color of(String label) => switch (label) {
    TaxLine.regulatoryDuty => const Color(0xFF3F72F6), // cobalt light
    TaxLine.salesTax => const Color(0xFFF5A524), // amber
    TaxLine.customsDuty => const Color(0xFF2CC6A8), // teal
    TaxLine.incomeTax => const Color(0xFF9B7BF7), // violet
    TaxLine.levy => const Color(0xFFF472B6), // pink
    _ => const Color(0xFF94A3B8),
  };

  /// Legend names.
  static String name(String label) => switch (label) {
    TaxLine.levy => 'Mobile levy',
    _ => label,
  };
}

/// `3 Dec 2026`.
String formatDay(DateTime d) => DateFormat('d MMM y').format(d);

/// `276.42`.
String formatRate(double r) => r.toStringAsFixed(2);

/// `aaj ka rate`, `1 Dec ka rate`, `aap ka rate`.
String rateLabel(FxRate r) => switch (r.source) {
  FxSource.live => 'aaj ka rate',
  FxSource.manual => 'aap ka rate',
  FxSource.stored => r.fetchedAt == null ? 'pichla rate' : '${DateFormat('d MMM').format(r.fetchedAt!)} ka rate',
  FxSource.bundled => r.date == null ? 'app ka rate' : '${DateFormat('d MMM').format(r.date!)} ka rate',
};

/// Why a provisional line is provisional (spec §5.6), one entry per marked line.
List<String> provisionalNotes(TaxBreakdown b, {required bool featurePhone}) => [
  for (final l in b.lines)
    if (l.provisional)
      if (l.label == TaxLine.levy)
        '\$100–200 slab ka levy: zyada tar reports Rs 200 kehti hain, kuch Rs 300 ya 600.'
      else if (l.label == TaxLine.incomeTax && b.mode == TaxMode.cnicNonFiler)
        'Non-filer ka income tax double: ek calculator ke mutabiq. Doosre source mein filer discount hi nahi.'
      else if (l.label == TaxLine.incomeTax && featurePhone)
        'Feature phone (button wala) ka income tax Rs 70: statutory table se, abhi confirm nahi.',
];

/// Stacked, colour-coded breakdown bar. Segments glide while the value moves
/// within a slab and snap with the spring curve when a slab boundary is crossed.
class TaxBreakdownBar extends StatefulWidget {
  const TaxBreakdownBar({super.key, required this.breakdown, this.height = 14, this.trackColor});

  final TaxBreakdown breakdown;
  final double height;
  final Color? trackColor;

  @override
  State<TaxBreakdownBar> createState() => _TaxBreakdownBarState();
}

class _TaxBreakdownBarState extends State<TaxBreakdownBar> {
  bool _snap = false;

  @override
  void didUpdateWidget(TaxBreakdownBar old) {
    super.didUpdateWidget(old);
    _snap = old.breakdown.slab != widget.breakdown.slab || old.breakdown.mode != widget.breakdown.mode;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = Motion.reduced(context);
    final amounts = {for (final l in widget.breakdown.lines) l.label: l.amountPkr};
    final sum = amounts.values.fold<int>(0, (a, b) => a + b);
    final duration = reduced ? Duration.zero : (_snap ? Motion.slow : Motion.fast);
    final curve = _snap ? Motion.spring : Motion.standard;
    return Semantics(
      label: 'Tax breakdown',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(widget.height),
        child: SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, c) {
              final w = c.maxWidth;
              var x = 0.0;
              return Stack(
                children: [
                  Positioned.fill(child: ColoredBox(color: widget.trackColor ?? p.fill)),
                  for (final label in TaxColors.order)
                    () {
                      final frac = sum == 0 ? 0.0 : (amounts[label] ?? 0) / sum;
                      final left = x * w;
                      x += frac;
                      final width = (frac * w - (frac > 0 ? 2 : 0)).clamp(0.0, w);
                      return AnimatedPositioned(
                        key: ValueKey(label),
                        duration: duration,
                        curve: curve,
                        left: left,
                        top: 0,
                        bottom: 0,
                        width: width,
                        child: _Segment(color: TaxColors.of(label)),
                      );
                    }(),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    final hsl = HSLColor.fromColor(color);
    final light = hsl.withLightness((hsl.lightness + 0.12).clamp(0.0, 1.0)).toColor();
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, color],
        ),
      ),
    );
  }
}

/// Legend: dot, name, a subtle "provisional" mark, amount.
class TaxLegend extends StatelessWidget {
  const TaxLegend({super.key, required this.breakdown, this.dense = false});

  final TaxBreakdown breakdown;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final byLabel = {for (final l in breakdown.lines) l.label: l};
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final label in TaxColors.order)
          if (byLabel[label] case final line?)
            Padding(
              padding: EdgeInsets.symmetric(vertical: dense ? 3 : 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: TaxColors.of(label),
                      borderRadius: BorderRadius.circular(3),
                      boxShadow: [BoxShadow(color: TaxColors.of(label).withValues(alpha: 0.4), blurRadius: 4)],
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 6,
                      runSpacing: 2,
                      children: [
                        Text(
                          TaxColors.name(label),
                          style: (dense ? AppTextStyles.caption : AppTextStyles.body).copyWith(
                            color: p.textSecondary,
                          ),
                        ),
                        if (line.provisional) const ProvisionalMark(),
                      ],
                    ),
                  ),
                  const SizedBox(width: Space.xs),
                  Text(
                    formatPkr(line.amountPkr),
                    style: (dense ? AppTextStyles.caption : AppTextStyles.bodyStrong).copyWith(
                      color: p.text,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Small dotted "≈ provisional" tag for figures sources disagree on.
class ProvisionalMark extends StatelessWidget {
  const ProvisionalMark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: 'Sources mein farq hai',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: p.fill,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text('≈ provisional', style: AppTextStyles.micro.copyWith(color: p.textTertiary)),
      ),
    );
  }
}

/// Small "est." pill for estimated customs values.
class EstimateMark extends StatelessWidget {
  const EstimateMark({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Tooltip(
      message: 'Andazan FBR value',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        decoration: BoxDecoration(
          color: p.unknown.tint,
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text('est.', style: AppTextStyles.micro.copyWith(color: p.unknown.text)),
      ),
    );
  }
}

/// Footnotes for the provisional marks.
class ProvisionalNotes extends StatelessWidget {
  const ProvisionalNotes({super.key, required this.notes});
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox.shrink();
    final p = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        for (final n in notes)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(LucideIcons.info, size: 12, color: p.textTertiary),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(n, style: AppTextStyles.caption.copyWith(color: p.textTertiary, height: 1.4)),
              ),
            ],
          ),
      ],
    );
  }
}

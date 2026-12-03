import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_formatters.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/navigation/app_navigation.dart';
import '../../model/tax.dart';
import '../../view_model/phones/phones_view_model.dart';
import '../calculator/widgets/tax_widgets.dart';
import 'widgets/phone_thumb.dart';

/// Phones tab (spec §5.7): search, brand chips, curated models with PKR price
/// and passport / CNIC tax at today's rate. A row opens a detail sheet that
/// can hand the model to the calculator.
class PhonesView extends ConsumerStatefulWidget {
  const PhonesView({super.key});

  @override
  ConsumerState<PhonesView> createState() => _PhonesViewState();
}

class _PhonesViewState extends ConsumerState<PhonesView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  PhonesViewModel get _vm => ref.read(phonesViewModelProvider.notifier);

  void _clear() {
    _search.clear();
    _vm.clearFilters();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final gutter = Space.gutter(context);
    final async = ref.watch(phonesViewModelProvider);
    final s = async.value;

    final header = SliverPadding(
      padding: EdgeInsets.fromLTRB(gutter, Space.sm, gutter, 0),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Phones', style: AppTextStyles.display.copyWith(color: p.text)),
            Text(
              s == null
                  ? 'Qeemat aur tax ek nazar mein'
                  : [
                      if (s.catalog.updated != null)
                        'Prices updated: ${DateFormat('d MMM y').format(s.catalog.updated!)}',
                      '\$1 = Rs ${s.rate.pkrPerUsd.toStringAsFixed(2)}',
                    ].join(' · '),
              style: AppTextStyles.body.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: Space.md),
            TextField(
              key: const Key('phonesSearch'),
              controller: _search,
              onChanged: _vm.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'iPhone 16, Galaxy S25, Hot 50…',
                prefixIcon: Icon(LucideIcons.search, size: 18, color: p.textTertiary),
                suffixIcon: (s?.query.isEmpty ?? true)
                    ? null
                    : IconButton(
                        tooltip: 'Saaf karein',
                        icon: Icon(LucideIcons.x, size: 18, color: p.textTertiary),
                        onPressed: () {
                          _search.clear();
                          _vm.setQuery('');
                        },
                      ),
                filled: true,
                fillColor: p.surface,
                border: OutlineInputBorder(
                  borderRadius: Radii.mdAll,
                  borderSide: BorderSide(color: p.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: Radii.mdAll,
                  borderSide: BorderSide(color: p.border),
                ),
              ),
            ),
            const SizedBox(height: Space.sm),
            if (s != null)
              SizedBox(
                height: 38,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _Chip(label: 'Sab', selected: s.brand == null, onTap: () => _vm.setBrand(null)),
                    for (final b in s.catalog.brands)
                      _Chip(label: b, selected: s.brand == b, onTap: () => _vm.setBrand(b)),
                  ],
                ),
              ),
            const SizedBox(height: Space.md),
          ],
        ),
      ),
    );

    final List<Widget> body = async.when(
      loading: () => [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          sliver: SliverList.list(
            children: [
              for (var i = 0; i < 6; i++)
                const Padding(
                  padding: EdgeInsets.only(bottom: Space.xs),
                  child: SkeletonCard(height: 84),
                ),
            ],
          ),
        ),
      ],
      error: (_, _) => [
        SliverFillRemaining(
          hasScrollBody: false,
          child: ErrorView(message: 'Phones ki list nahi khul saki.', onRetry: _vm.retry),
        ),
      ],
      data: (s) {
        if (s.results.isEmpty) {
          return [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: EdgeInsets.only(bottom: navBarClearance(context)),
                child: EmptyView(
                  title: 'Koi phone nahi mila',
                  message: 'Spelling check karein, ya calculator mein dollar value khud dalein.',
                  icon: LucideIcons.calculator,
                  actionLabel: s.filtering ? 'Filters hatayein' : 'Calculator kholein',
                  onAction: s.filtering ? _clear : () => context.push(AppRoutes.calculator),
                ),
              ),
            ),
          ];
        }
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(gutter, 0, gutter, navBarClearance(context) + Space.md),
            sliver: SliverList.builder(
              itemCount: s.results.length + 1,
              itemBuilder: (context, i) {
                if (i == s.results.length) return _Footer(source: s.catalog.source);
                final q = s.results[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: Space.xs),
                  child: _PhoneRow(quote: q, onTap: () => _openDetail(q)).reveal(context, index: i),
                );
              },
            ),
          ),
        ];
      },
    );

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [header, ...body],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDetail(PhoneQuote q) async {
    FocusScope.of(context).unfocus();
    final open = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PhoneDetailSheet(quote: q),
    );
    if (open == true && mounted) await context.push(AppRoutes.calculatorFor(phoneId: q.phone.id));
  }
}

class _PhoneRow extends StatelessWidget {
  const _PhoneRow({required this.quote, required this.onTap});
  final PhoneQuote quote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ph = quote.phone;
    return Pressable(
      onTap: onTap,
      semanticLabel: '${ph.displayName}, passport tax ${formatPkr(quote.passport)}',
      borderRadius: Radii.lgAll,
      child: Container(
        padding: const EdgeInsets.all(Space.sm),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            PhoneThumb(brand: ph.brand, size: 56, featurePhone: ph.featurePhone),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ph.shortName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyStrong.copyWith(color: p.text),
                  ),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          [
                            ph.brand,
                            if (ph.pricePkr != null) formatPkr(ph.pricePkr!) else '\$${ph.usd.round()}',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                        ),
                      ),
                      if (ph.estimate) ...[const SizedBox(width: 6), const EstimateMark()],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      _TaxPill(label: 'Passport', value: quote.passport),
                      _TaxPill(label: 'CNIC', value: quote.cnic),
                    ],
                  ),
                ],
              ),
            ),
            Icon(LucideIcons.chevronRight, color: p.textTertiary),
          ],
        ),
      ),
    );
  }
}

class _TaxPill extends StatelessWidget {
  const _TaxPill({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: p.primaryWash, borderRadius: BorderRadius.circular(Radii.pill)),
      child: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: TextStyle(color: p.textSecondary),
            ),
            TextSpan(
              text: formatPkr(value),
              style: TextStyle(color: p.primaryText, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        style: AppTextStyles.caption.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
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
    return Padding(
      padding: const EdgeInsets.only(right: Space.xs),
      child: Pressable(
        onTap: onTap,
        selected: selected,
        semanticLabel: label,
        borderRadius: BorderRadius.circular(Radii.pill),
        child: AnimatedContainer(
          duration: Motion.base,
          curve: Motion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.inverse : p.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: selected ? p.inverse : p.border),
          ),
          child: Text(
            label,
            style: AppTextStyles.caption.copyWith(color: selected ? p.onInverse : p.text, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.source});
  final String source;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Space.md),
      child: Text(
        [
          'Tax andaza hai; asli amount DIRBS/WeBOC par PSID wale din ke rate se banta hai.',
          if (source.isNotEmpty) 'Values: $source',
        ].join('\n'),
        textAlign: TextAlign.center,
        style: AppTextStyles.caption.copyWith(color: p.textTertiary),
      ),
    );
  }
}

/// Model detail: value, price and tax in all three modes; "Calculator mein
/// kholein" pops `true`.
class PhoneDetailSheet extends StatelessWidget {
  const PhoneDetailSheet({super.key, required this.quote});
  final PhoneQuote quote;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ph = quote.phone;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
      ),
      padding: EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, MediaQuery.paddingOf(context).bottom + Space.lg),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: Space.md),
                decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            Row(
              children: [
                PhoneThumb(brand: ph.brand, size: 84, featurePhone: ph.featurePhone).pop(context),
                const SizedBox(width: Space.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(ph.brand.toUpperCase(), style: AppTextStyles.micro.copyWith(color: p.textTertiary)),
                      Text(ph.shortName, style: AppTextStyles.title.copyWith(color: p.text)),
                      const SizedBox(height: Space.xxs),
                      Row(
                        children: [
                          Text(
                            'FBR value \$${ph.usd.round()}${ph.year == null ? '' : ' · ${ph.year}'}',
                            style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                          ),
                          if (ph.estimate) ...[const SizedBox(width: 6), const EstimateMark()],
                        ],
                      ),
                      if (ph.pricePkr != null)
                        Text(
                          'Market: ${formatPkr(ph.pricePkr!)}'
                          '${ph.priceDate == null ? '' : ' (${DateFormat('MMM y').format(ph.priceDate!)})'}',
                          style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: Space.lg),
            for (final m in TaxMode.values)
              _ModeRow(mode: m, breakdown: quote.breakdowns[m]!, highlight: m == TaxMode.passport),
            if (ph.valueNote != null) ...[
              const SizedBox(height: Space.xs),
              Text(ph.valueNote!, style: AppTextStyles.caption.copyWith(color: p.textTertiary)),
            ],
            const SizedBox(height: Space.sm),
            Text(
              'Andaza hai. Final amount DIRBS/WeBOC par.',
              style: AppTextStyles.caption.copyWith(color: p.textTertiary),
            ),
            const SizedBox(height: Space.lg),
            PrimaryButton(
              label: 'Calculator mein kholein',
              icon: LucideIcons.calculator,
              onPressed: () => Navigator.of(context).pop(true),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({required this.mode, required this.breakdown, this.highlight = false});
  final TaxMode mode;
  final TaxBreakdown breakdown;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: Space.xs),
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      decoration: BoxDecoration(
        color: highlight ? p.primaryWash : p.surface,
        borderRadius: Radii.mdAll,
        border: Border.all(color: highlight ? p.primaryTint : p.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(mode.label, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
          ),
          AnimatedRupees(
            breakdown.total,
            style: AppTextStyles.moneySm.copyWith(color: highlight ? p.primaryText : p.text),
          ),
        ],
      ),
    );
  }
}

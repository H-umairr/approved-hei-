import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_formatters.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../../repository/apis/fx_api.dart';
import '../../model/phone.dart';
import '../../model/tax.dart';
import '../../view_model/calculator/calculator_view_model.dart';
import '../phones/widgets/phone_thumb.dart';
import 'widgets/tax_widgets.dart';

/// Offline PTA tax calculator (spec §5.6). Pushed at `/calculator?usd=&phone=`.
class CalculatorView extends ConsumerWidget {
  const CalculatorView({super.key, this.usd, this.phoneId});

  /// Prefilled FBR value in US$.
  final double? usd;

  /// Prefilled phone from `phones.json` (wins over [usd]).
  final String? phoneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final provider = calculatorViewModelProvider(CalculatorArgs(usd: usd, phoneId: phoneId));
    final async = ref.watch(provider);
    final gutter = Space.gutter(context);
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
            child: switch (async) {
              AsyncData(:final value) => _CalculatorBody(state: value, provider: provider),
              AsyncError() => Column(
                children: [
                  Padding(padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, 0), child: const _Header()),
                  Expanded(
                    child: ErrorView(
                      message: 'Tax table load nahi hua. App dobara kholein.',
                      onRetry: () => ref.invalidate(provider),
                    ),
                  ),
                ],
              ),
              _ => ListView(
                padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, Space.xxxl),
                children: const [
                  _Header(),
                  SizedBox(height: Space.lg),
                  LoadingView(status: 'Slabs aa rahe hain…'),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({this.effectiveFrom, this.onRefresh});

  final DateTime? effectiveFrom;

  /// Null hides the refresh button (while loading).
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        IconDisc(icon: LucideIcons.chevronLeft, semanticLabel: 'Wapas', onTap: () => context.pop()),
        const SizedBox(width: Space.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tax calculator',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.headline.copyWith(color: p.text),
              ),
              Text(
                'Offline andaza · ${fiscalYearLabel(effectiveFrom)} slabs',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: p.textSecondary),
              ),
            ],
          ),
        ),
        if (onRefresh != null) ...[const SizedBox(width: Space.sm), _RefreshButton(onRefresh: onRefresh!)],
      ],
    );
  }
}

/// Pulls today's dollar rate and the latest slab table; spins while busy.
class _RefreshButton extends StatefulWidget {
  const _RefreshButton({required this.onRefresh});
  final Future<void> Function() onRefresh;

  @override
  State<_RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<_RefreshButton> {
  bool _busy = false;

  Future<void> _tap() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRefresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    if (_busy) {
      return Semantics(
        label: 'Rates aa rahe hain',
        child: SizedBox.square(
          dimension: 44,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CircularProgressIndicator(strokeWidth: 2.4, color: p.primary),
          ),
        ),
      );
    }
    return IconDisc(
      key: const Key('ratesRefresh'),
      icon: LucideIcons.refreshCw,
      semanticLabel: 'Rates refresh karein',
      onTap: _tap,
    );
  }
}

class _CalculatorBody extends ConsumerWidget {
  const _CalculatorBody({required this.state, required this.provider});

  final CalculatorState state;
  final AsyncNotifierProvider<CalculatorViewModel, CalculatorState> provider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(provider.notifier);
    final gutter = Space.gutter(context);
    final cliff = state.cliff;
    final b = state.breakdown;
    return ListView(
      padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, MediaQuery.paddingOf(context).bottom + Space.xxxl),
      children: [
        _Header(effectiveFrom: state.calculator.effectiveFrom, onRefresh: () => _refresh(vm)),
        const SizedBox(height: Space.lg),
        StaggeredColumn(
          spacing: Space.md,
          children: [
            _ModeSwitch(mode: state.mode, onChanged: vm.setMode),
            _PhonePicker(
              phone: state.phone,
              enabled: state.catalog != null,
              onPick: () => _openPicker(context, vm),
              onClear: vm.clearPhone,
            ),
            _ValueCard(state: state, vm: vm),
            _RateLine(rate: state.rate, onEdit: () => _editRate(context, vm, state.rate)),
            _TotalCard(state: state),
            if (cliff != null) _CliffTipCard(tip: cliff),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TaxLegend(breakdown: b),
                  if (b.provisional) ...[
                    const SizedBox(height: Space.sm),
                    ProvisionalNotes(notes: provisionalNotes(b, featurePhone: state.featurePhone)),
                  ],
                ],
              ),
            ),
            const _OverseasNote(),
            const _Disclaimer(),
          ],
        ),
      ],
    );
  }

  Future<void> _refresh(CalculatorViewModel vm) async {
    final r = await vm.refreshRates();
    AppSnackbar.show(r.message, tone: r.ok ? SnackTone.success : SnackTone.warning);
  }

  Future<void> _openPicker(BuildContext context, CalculatorViewModel vm) async {
    final phone = await showModalBottomSheet<Phone>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PhonePickerSheet(search: vm.searchPhones),
    );
    if (phone != null) vm.pickPhone(phone);
  }

  Future<void> _editRate(BuildContext context, CalculatorViewModel vm, FxRate rate) async {
    final result = await showModalBottomSheet<_RateEdit>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RateSheet(rate: rate),
    );
    if (result == null) return;
    await vm.setRate(result.rate);
  }
}

// ── Mode switch ────────────────────────────────────────────────────────────

class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({required this.mode, required this.onChanged});

  final TaxMode mode;
  final ValueChanged<TaxMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final reduced = Motion.reduced(context);
    final i = TaxMode.values.indexOf(mode);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: p.fill,
        borderRadius: BorderRadius.circular(Radii.lg),
        border: Border.all(color: p.border),
      ),
      child: IntrinsicHeight(
        child: Stack(
          children: [
            Positioned.fill(
              child: AnimatedAlign(
                alignment: Alignment(-1 + i * 1.0, 0),
                duration: reduced ? Duration.zero : Motion.slow,
                curve: Motion.spring,
                child: FractionallySizedBox(
                  widthFactor: 1 / 3,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.surfaceRaised,
                      borderRadius: BorderRadius.circular(Radii.md),
                      boxShadow: Elevation.soft(p.isDark),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              children: [
                for (final m in TaxMode.values)
                  Expanded(
                    child: Pressable(
                      onTap: () => onChanged(m),
                      selected: m == mode,
                      semanticLabel: m.label,
                      borderRadius: BorderRadius.circular(Radii.md),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
                        child: AnimatedDefaultTextStyle(
                          duration: Motion.fast,
                          style: AppTextStyles.caption.copyWith(
                            fontWeight: FontWeight.w700,
                            color: m == mode ? p.text : p.textSecondary,
                          ),
                          child: Text(m.label, textAlign: TextAlign.center, maxLines: 2),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Phone picker ───────────────────────────────────────────────────────────

class _PhonePicker extends StatelessWidget {
  const _PhonePicker({required this.phone, required this.enabled, required this.onPick, required this.onClear});

  final Phone? phone;
  final bool enabled;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ph = phone;
    return AppCard(
      onTap: enabled ? onPick : null,
      semanticLabel: 'Model chunein',
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.sm),
      child: Row(
        children: [
          if (ph != null)
            PhoneThumb(brand: ph.brand, size: 48, featurePhone: ph.featurePhone)
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: p.primaryTint, borderRadius: Radii.smAll),
              child: Icon(LucideIcons.smartphone, size: 22, color: p.primaryText),
            ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ph == null ? 'Model chunein' : ph.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyStrong.copyWith(color: p.text),
                ),
                const SizedBox(height: 2),
                if (ph == null)
                  Text(
                    'Ya neeche dollar value khud set karein',
                    style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                  )
                else
                  Wrap(
                    spacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'FBR value \$${_usd(ph.usd)}',
                        style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                      ),
                      if (ph.estimate) const EstimateMark(),
                    ],
                  ),
              ],
            ),
          ),
          if (ph != null)
            IconDisc(icon: LucideIcons.x, size: 36, semanticLabel: 'Model hatayein', onTap: onClear)
          else
            Icon(LucideIcons.chevronRight, size: 20, color: p.textTertiary),
        ],
      ),
    );
  }
}

class _PhonePickerSheet extends StatefulWidget {
  const _PhonePickerSheet({required this.search});
  final List<Phone> Function(String query) search;

  @override
  State<_PhonePickerSheet> createState() => _PhonePickerSheetState();
}

class _PhonePickerSheetState extends State<_PhonePickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final results = widget.search(_query);
    return DraggableScrollableSheet(
      initialChildSize: 0.86,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      expand: false,
      builder: (context, controller) => _SheetSurface(
        child: Column(
          children: [
            const _Grabber(),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.lg, Space.xs, Space.lg, Space.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Model chunein', style: AppTextStyles.title.copyWith(color: p.text)),
                  const SizedBox(height: Space.sm),
                  _SearchField(hint: 'iPhone 16, S25 Ultra, Hot 50…', onChanged: (q) => setState(() => _query = q)),
                ],
              ),
            ),
            Expanded(
              child: results.isEmpty
                  ? ListView(
                      controller: controller,
                      children: const [
                        EmptyView(
                          title: 'Koi phone nahi mila',
                          message: 'Spelling check karein, ya dollar value khud dalein.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      controller: controller,
                      padding: EdgeInsets.fromLTRB(
                        Space.lg,
                        0,
                        Space.lg,
                        MediaQuery.paddingOf(context).bottom + Space.lg,
                      ),
                      itemCount: results.length,
                      separatorBuilder: (_, _) => Divider(height: 1, color: p.divider),
                      itemBuilder: (context, i) {
                        final ph = results[i];
                        return Pressable(
                          onTap: () => Navigator.of(context).pop(ph),
                          semanticLabel: ph.displayName,
                          borderRadius: Radii.smAll,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: Space.xs),
                            child: Row(
                              children: [
                                PhoneThumb(brand: ph.brand, size: 40, featurePhone: ph.featurePhone),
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
                                      Text(ph.brand, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                                    ],
                                  ),
                                ),
                                Text(
                                  '\$${_usd(ph.usd)}',
                                  style: AppTextStyles.bodyStrong.copyWith(
                                    color: p.text,
                                    fontFeatures: const [FontFeature.tabularFigures()],
                                  ),
                                ),
                                if (ph.estimate) ...[const SizedBox(width: 6), const EstimateMark()],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Value: number field + slab slider ─────────────────────────────────────

class _ValueCard extends StatefulWidget {
  const _ValueCard({required this.state, required this.vm});
  final CalculatorState state;
  final CalculatorViewModel vm;

  @override
  State<_ValueCard> createState() => _ValueCardState();
}

class _ValueCardState extends State<_ValueCard> {
  late final TextEditingController _field = TextEditingController(text: _usd(widget.state.usd));
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(_ValueCard old) {
    super.didUpdateWidget(old);
    final v = widget.state.usd;
    if (!_focus.hasFocus && double.tryParse(_field.text) != v) _field.text = _usd(v);
  }

  @override
  void dispose() {
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _typed(String text) {
    final v = double.tryParse(text);
    if (v != null && v > 0) widget.vm.setUsd(math.min(v, 20000));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final s = widget.state;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('FBR VALUE (US\$)', style: AppTextStyles.micro.copyWith(color: p.textTertiary)),
              ),
              AnimatedSwitcher(
                duration: Motion.reduced(context) ? Duration.zero : Motion.base,
                transitionBuilder: (c, a) => ScaleTransition(
                  scale: Tween<double>(begin: 0.8, end: 1).animate(CurvedAnimation(parent: a, curve: Motion.spring)),
                  child: FadeTransition(opacity: a, child: c),
                ),
                child: Container(
                  key: ValueKey(s.breakdown.slab.label),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: p.primaryTint, borderRadius: BorderRadius.circular(Radii.pill)),
                  child: Text(
                    '${s.breakdown.slab.label} slab',
                    style: AppTextStyles.micro.copyWith(color: p.primaryText),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text('\$', style: AppTextStyles.money.copyWith(color: p.textTertiary)),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  key: const Key('usdField'),
                  controller: _field,
                  focusNode: _focus,
                  onChanged: _typed,
                  onSubmitted: _typed,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,5}(\.\d{0,2})?'))],
                  style: AppTextStyles.money.copyWith(color: p.text),
                  cursorColor: p.primary,
                  decoration: const InputDecoration(
                    isDense: true,
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.zero,
                    hintText: '0',
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.sm),
          _SlabSlider(
            usd: s.usd,
            boundaries: s.calculator.boundaries,
            onChanged: (v) {
              _focus.unfocus();
              widget.vm.setUsd(v);
            },
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final (i, label) in const ['\$10', '\$100', '\$500', '\$2,000'].indexed) ...[
                if (i > 0) const Spacer(),
                Text(
                  label,
                  style: AppTextStyles.micro.copyWith(color: label == '\$500' ? p.taxDue.text : p.textTertiary),
                ),
              ],
            ],
          ),
          if (s.usd <= 30) ...[
            const SizedBox(height: Space.sm),
            Row(
              children: [
                Expanded(
                  child: Text('Feature phone (button wala)', style: AppTextStyles.body.copyWith(color: p.text)),
                ),
                Switch.adaptive(value: s.featurePhone, onChanged: widget.vm.setFeaturePhone),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// $10–$2,000 slider on a square-root scale (so $500 sits mid-track), with a
/// tick at every slab boundary.
class _SlabSlider extends StatelessWidget {
  const _SlabSlider({required this.usd, required this.boundaries, required this.onChanged});

  final double usd;
  final List<double> boundaries;
  final ValueChanged<double> onChanged;

  static const _min = CalculatorState.minUsd;
  static const _max = CalculatorState.maxUsd;
  static const _thumb = 26.0;

  static double toT(double usd) => math.sqrt(((usd.clamp(_min, _max) - _min) / (_max - _min)).clamp(0.0, 1.0));
  static double fromT(double t) => (_min + (_max - _min) * t * t).roundToDouble();

  void _at(double dx, double width) {
    final t = ((dx - _thumb / 2) / (width - _thumb)).clamp(0.0, 1.0);
    onChanged(fromT(t));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final step = usd < 100 ? 1.0 : (usd < 500 ? 5.0 : 10.0);
    return Semantics(
      slider: true,
      label: 'FBR value',
      value: '\$${_usd(usd)}',
      increasedValue: '\$${_usd(math.min(_max, usd + step))}',
      decreasedValue: '\$${_usd(math.max(_min, usd - step))}',
      onIncrease: () => onChanged(math.min(_max, usd + step)),
      onDecrease: () => onChanged(math.max(_min, usd - step)),
      child: LayoutBuilder(
        builder: (context, c) {
          final w = c.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => _at(d.localPosition.dx, w),
            onHorizontalDragUpdate: (d) => _at(d.localPosition.dx, w),
            child: SizedBox(
              height: 36,
              width: w,
              child: CustomPaint(
                painter: _SliderPainter(
                  t: toT(usd),
                  ticks: [for (final b in boundaries) toT(b)],
                  cliffTick: toT(500),
                  thumb: _thumb,
                  track: p.fill,
                  tick: p.borderStrong,
                  cliff: p.taxDue.solid,
                  active: [p.primaryLight, p.primary],
                  thumbFill: AppColors.white,
                  ring: p.primary,
                  dark: p.isDark,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SliderPainter extends CustomPainter {
  _SliderPainter({
    required this.t,
    required this.ticks,
    required this.cliffTick,
    required this.thumb,
    required this.track,
    required this.tick,
    required this.cliff,
    required this.active,
    required this.thumbFill,
    required this.ring,
    required this.dark,
  });

  final double t;
  final List<double> ticks;
  final double cliffTick;
  final double thumb;
  final Color track, tick, cliff, thumbFill, ring;
  final List<Color> active;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final x0 = thumb / 2;
    final span = size.width - thumb;
    double x(double v) => x0 + span * v;
    const trackH = 8.0;

    final trackRect = RRect.fromLTRBR(x0, cy - trackH / 2, x0 + span, cy + trackH / 2, const Radius.circular(trackH));
    canvas.drawRRect(trackRect, Paint()..color = track);

    final activeRect = Rect.fromLTRB(x0, cy - trackH / 2, x(t), cy + trackH / 2);
    if (activeRect.width > 0) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(activeRect, const Radius.circular(trackH)),
        Paint()..shader = LinearGradient(colors: active).createShader(activeRect),
      );
    }

    for (final v in ticks) {
      final isCliff = (v - cliffTick).abs() < 1e-9;
      final passed = v <= t;
      canvas.drawLine(
        Offset(x(v), cy - (isCliff ? 11 : 8)),
        Offset(x(v), cy + (isCliff ? 11 : 8)),
        Paint()
          ..color = isCliff ? cliff : (passed ? Colors.white.withValues(alpha: 0.7) : tick)
          ..strokeWidth = isCliff ? 2.2 : 1.4
          ..strokeCap = StrokeCap.round,
      );
    }

    final c = Offset(x(t), cy);
    canvas.drawCircle(
      c.translate(0, 2),
      thumb / 2,
      Paint()
        ..color = Colors.black.withValues(alpha: dark ? 0.5 : 0.18)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(
      c,
      thumb / 2,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [thumbFill, const Color(0xFFE6EBF5)],
        ).createShader(Rect.fromCircle(center: c, radius: thumb / 2)),
    );
    canvas.drawCircle(
      c,
      thumb / 2 - 1,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ring,
    );
    canvas.drawCircle(c, 4, Paint()..color = ring);
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.t != t || old.track != track || old.ring != ring || old.dark != dark || old.ticks.length != ticks.length;
}

// ── Rate line ──────────────────────────────────────────────────────────────

class _RateLine extends StatelessWidget {
  const _RateLine({required this.rate, required this.onEdit});
  final FxRate rate;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final offline = rate.source == FxSource.stored || rate.source == FxSource.bundled;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.xxs),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: offline ? p.taxDue.tint : p.approved.tint,
              borderRadius: BorderRadius.circular(Radii.pill),
            ),
            child: Icon(LucideIcons.dollarSign, size: 16, color: offline ? p.taxDue.text : p.approved.text),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: 'Rs ${formatRate(rate.pkrPerUsd)} / \$',
                        style: AppTextStyles.bodyStrong.copyWith(
                          color: p.text,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      TextSpan(
                        text: ' · ${rateLabel(rate)}',
                        style: AppTextStyles.body.copyWith(color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                Text(
                  'Asli tax PSID wale din ke FBR rate par banta hai.',
                  style: AppTextStyles.caption.copyWith(color: p.textTertiary),
                ),
              ],
            ),
          ),
          IconDisc(icon: LucideIcons.pencil, size: 38, semanticLabel: 'Rate badlein', onTap: onEdit),
        ],
      ),
    );
  }
}

class _RateEdit {
  const _RateEdit(this.rate);

  /// Null = back to the live rate.
  final double? rate;
}

class _RateSheet extends StatefulWidget {
  const _RateSheet({required this.rate});
  final FxRate rate;

  @override
  State<_RateSheet> createState() => _RateSheetState();
}

class _RateSheetState extends State<_RateSheet> {
  late final TextEditingController _c = TextEditingController(text: formatRate(widget.rate.pkrPerUsd));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  double? get _value {
    final v = double.tryParse(_c.text);
    return v != null && v >= 50 && v <= 5000 ? v : null;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _SheetSurface(
        child: Padding(
          padding: EdgeInsets.fromLTRB(Space.lg, 0, Space.lg, MediaQuery.paddingOf(context).bottom + Space.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Grabber(),
              Text('Dollar rate', style: AppTextStyles.title.copyWith(color: p.text)),
              const SizedBox(height: 4),
              Text(
                'Bank ya PSID wala rate maloom hai to yahan likhein.',
                style: AppTextStyles.body.copyWith(color: p.textSecondary),
              ),
              const SizedBox(height: Space.md),
              TextField(
                controller: _c,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}(\.\d{0,4})?'))],
                onChanged: (_) => setState(() {}),
                style: AppTextStyles.moneySm.copyWith(color: p.text),
                decoration: InputDecoration(
                  prefixText: 'Rs ',
                  suffixText: '/ \$',
                  filled: true,
                  fillColor: p.fill,
                  border: const OutlineInputBorder(borderRadius: Radii.mdAll, borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: Space.md),
              PrimaryButton(
                label: 'Ye rate lagayein',
                onPressed: _value == null ? null : () => Navigator.of(context).pop(_RateEdit(_value)),
              ),
              if (widget.rate.source == FxSource.manual) ...[
                const SizedBox(height: Space.sm),
                GhostButton(
                  label: 'Live rate wapas',
                  icon: LucideIcons.rotateCcw,
                  onPressed: () => Navigator.of(context).pop(const _RateEdit(null)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// ── Total card ─────────────────────────────────────────────────────────────

class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.state});
  final CalculatorState state;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final b = state.breakdown;
    final on = p.onInverse;
    return Container(
      key: const Key('totalCard'),
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        borderRadius: Radii.xlAll,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? [const Color(0xFFFFFFFF), const Color(0xFFE4EAF8)]
              : [const Color(0xFF1B2A55), AppColors.ink, const Color(0xFF0A1230)],
        ),
        boxShadow: [
          BoxShadow(
            color: (p.isDark ? Colors.black : AppColors.ink).withValues(alpha: p.isDark ? 0.5 : 0.28),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${b.mode.label.toUpperCase()} · KUL TAX',
            style: AppTextStyles.micro.copyWith(color: on.withValues(alpha: 0.6)),
          ),
          const SizedBox(height: Space.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AnimatedRupees(b.total, style: AppTextStyles.money.copyWith(color: on, fontSize: 38)),
          ),
          const SizedBox(height: 4),
          Text(
            'Customs value ${formatPkr(b.customsValuePkr)} (\$${_usd(b.usd)} × ${formatRate(b.rate)})',
            style: AppTextStyles.caption.copyWith(color: on.withValues(alpha: 0.65)),
          ),
          const SizedBox(height: Space.md),
          TaxBreakdownBar(breakdown: b, trackColor: on.withValues(alpha: 0.1)),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.sm,
            runSpacing: 6,
            children: [
              for (final l in TaxColors.order)
                if (b.lines.any((x) => x.label == l))
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(color: TaxColors.of(l), borderRadius: BorderRadius.circular(2)),
                      ),
                      const SizedBox(width: 5),
                      Text(TaxColors.name(l), style: AppTextStyles.caption.copyWith(color: on.withValues(alpha: 0.75))),
                    ],
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Tips and notes ─────────────────────────────────────────────────────────

class _CliffTipCard extends StatelessWidget {
  const _CliffTipCard({required this.tip});
  final CliffTip tip;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = p.taxDue;
    final d = _usd(tip.distanceUsd);
    final title = tip.above ? '\$500 ki line se \$$d upar' : '\$500 ki line se sirf \$$d neeche';
    final body = tip.above
        ? '\$500 tak 18% sales tax hai, upar 25% poori value par. Is value par ${formatPkr(tip.jumpPkr)} zyada '
              'lag raha hai jitna \$500 wale phone par lagta.'
        : 'Value \$500 se upar gayi to sales tax 18% se 25% ho jata hai, poori value par. '
              'Sirf ek dollar upar = ${formatPkr(tip.jumpPkr)} zyada tax.';
    return Container(
      key: const Key('cliffTip'),
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(
        color: t.tint,
        borderRadius: Radii.lgAll,
        border: Border.all(color: t.solid.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(LucideIcons.triangleAlert, size: 20, color: t.solid),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyStrong.copyWith(color: t.text)),
                const SizedBox(height: 2),
                Text(body, style: AppTextStyles.body.copyWith(color: t.text, height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    ).pop(context, from: 0.9);
  }
}

class _OverseasNote extends StatelessWidget {
  const _OverseasNote();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      color: p.primaryWash,
      shadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: p.primaryTint, borderRadius: Radii.smAll),
            child: Icon(LucideIcons.planeLanding, size: 19, color: p.primaryText),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Bahar se aaye hain?', style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                const SizedBox(height: 2),
                Text(
                  'Overseas Pakistani aur foreigners ek phone 120 din tak bina tax temporary register kar sakte hain, '
                  'apni Pakistani SIM ke saath (DIRBS → Temporary Registration). Har visit par dobara apply karein. '
                  'Passport rate sirf arrival ke 60 din ke andar milta hai.',
                  style: AppTextStyles.body.copyWith(color: p.textSecondary, height: 1.45),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: Space.xs),
      child: Column(
        children: [
          Text(
            'Andaza hai. Final amount DIRBS/WeBOC par.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: p.textSecondary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Slabs 1 July 2026 se. ${AppStrings.disclaimerShort}',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: p.textTertiary),
          ),
        ],
      ),
    );
  }
}

// ── Sheet chrome ───────────────────────────────────────────────────────────

class _SheetSurface extends StatelessWidget {
  const _SheetSurface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: p.surfaceRaised,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(Radii.xl)),
        boxShadow: Elevation.floating(p.isDark),
      ),
      child: child,
    );
  }
}

class _Grabber extends StatelessWidget {
  const _Grabber();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 5,
      margin: const EdgeInsets.symmetric(vertical: Space.sm),
      decoration: BoxDecoration(color: context.palette.borderStrong, borderRadius: BorderRadius.circular(3)),
    ),
  );
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.hint, required this.onChanged});
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return TextField(
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTextStyles.body.copyWith(color: p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: AppTextStyles.body.copyWith(color: p.textTertiary),
        prefixIcon: Icon(LucideIcons.search, size: 18, color: p.textTertiary),
        filled: true,
        fillColor: p.fill,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: const OutlineInputBorder(borderRadius: Radii.mdAll, borderSide: BorderSide.none),
        enabledBorder: const OutlineInputBorder(borderRadius: Radii.mdAll, borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: Radii.mdAll,
          borderSide: BorderSide(color: p.primary),
        ),
      ),
    );
  }
}

/// `878`, `500.5`.
String _usd(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_formatters.dart';
import '../../../config/app_strings.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/surfaces/canvas_pattern.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../model/check_record.dart';
import '../../model/imei.dart';
import '../../view_model/batch/batch_view_model.dart';

/// Shop batch scanning (spec §5.9): scan many boxes, then "Sab check karein".
class BatchView extends ConsumerStatefulWidget {
  const BatchView({super.key, this.batchId});

  /// Null opens a new batch.
  final int? batchId;

  @override
  ConsumerState<BatchView> createState() => _BatchViewState();
}

class _BatchViewState extends ConsumerState<BatchView> {
  late final _provider = batchViewModelProvider(widget.batchId);
  BatchViewModel get _vm => ref.read(_provider.notifier);
  late final _name = TextEditingController(text: ref.read(_provider).name);
  final _manual = TextEditingController();
  bool _showManual = false;

  @override
  void dispose() {
    _name.dispose();
    _manual.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final imeis = await context.push<List<String>>('${AppRoutes.scan}?batch=1');
    if (imeis == null || imeis.isEmpty || !mounted) return;
    await _vm.addImeis(imeis);
  }

  Future<void> _addManual() async {
    if (await _vm.addManual(_manual.text)) _manual.clear();
  }

  Future<void> _delete() async {
    final s = ref.read(_provider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _ConfirmDelete(count: s.rows.length, name: s.name),
    );
    if (ok != true || !mounted) return;
    if (await _vm.deleteBatch() && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(_provider);
    final p = context.palette;
    final gutter = Space.gutter(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    final Widget body;
    if (s.loading) {
      body = const SliverToBoxAdapter(child: LoadingView(status: 'Batch khul raha hai…'));
    } else if (s.error != null && s.rows.isEmpty) {
      body = SliverFillRemaining(
        hasScrollBody: false,
        child: ErrorView(message: s.error!, onRetry: () => ref.invalidate(_provider)),
      );
    } else {
      body = SliverList.list(
        children: [
          _Hero(state: s, name: _name, onName: _vm.setName, onRun: _vm.runAll, onStop: _vm.stop).reveal(context),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: PrimaryButton(
                  label: 'Scan karein',
                  icon: LucideIcons.scanBarcode,
                  onPressed: s.running ? null : _scan,
                ),
              ),
              const SizedBox(width: Space.sm),
              Expanded(
                child: GhostButton(
                  label: 'Khud likhein',
                  icon: LucideIcons.keyboard,
                  onPressed: () => setState(() => _showManual = !_showManual),
                ),
              ),
            ],
          ).reveal(context, index: 1),
          AnimatedSize(
            duration: Motion.reduced(context) ? Duration.zero : Motion.base,
            curve: Motion.emphasized,
            alignment: Alignment.topCenter,
            child: _showManual
                ? Padding(
                    padding: const EdgeInsets.only(top: Space.sm),
                    child: _ManualAdd(controller: _manual, shake: s.manualShake, onAdd: _addManual),
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: Space.lg),
          if (s.rows.isEmpty)
            EmptyView(
              title: 'Batch khaali hai',
              message: 'Dabbon ke barcode scan karein ya IMEI khud likhein, list yahan banegi.',
              actionLabel: 'Scan karein',
              icon: LucideIcons.scanBarcode,
              onAction: _scan,
            )
          else ...[
            Row(
              children: [
                Expanded(
                  child: Text('IMEI list', style: AppTextStyles.headline.copyWith(color: p.text)),
                ),
                Text('${s.rows.length}', style: AppTextStyles.bodyStrong.copyWith(color: p.textSecondary)),
              ],
            ),
            const SizedBox(height: Space.sm),
            for (var i = 0; i < s.rows.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: Space.xs),
                child: _Row(
                  key: ValueKey('batch-row-${s.rows[i].id}'),
                  record: s.rows[i],
                  active: s.active == s.rows[i].id,
                  onTap: () => context.push(AppRoutes.result(s.rows[i].id)),
                  onRetry: s.running || s.active != null ? null : () => _vm.retry(s.rows[i].id),
                ).reveal(context, index: i + 2),
              ),
          ],
        ],
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: p.canvas,
        body: CanvasBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(gutter, Space.xs, gutter, Space.xs),
                  child: Row(
                    children: [
                      IconDisc(icon: LucideIcons.chevronLeft, onTap: () => context.pop(), semanticLabel: 'Wapas'),
                      Expanded(
                        child: Text(
                          'Batch scan',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headline.copyWith(color: p.text),
                        ),
                      ),
                      if (!s.isNew)
                        IconDisc(
                          key: const ValueKey('batch-delete'),
                          icon: LucideIcons.trash2,
                          onTap: s.running ? null : _delete,
                          semanticLabel: 'Batch delete karein',
                          foreground: p.blocked.solid,
                        )
                      else
                        const SizedBox(width: 44),
                    ],
                  ),
                ),
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
                      child: CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(gutter, Space.sm, gutter, bottom + Space.xxl),
                            sliver: body,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.state,
    required this.name,
    required this.onName,
    required this.onRun,
    required this.onStop,
  });

  final BatchState state;
  final TextEditingController name;
  final ValueChanged<String> onName;
  final VoidCallback onRun;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final s = state;
    final white = AppColors.white;
    final accent = context.palette.accent;
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon3D(Icon3DKind.boxes, size: 52, float: true),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(s.isNew ? 'BATCH KA NAAM' : 'BATCH', style: AppTextStyles.micro.copyWith(color: accent)),
                    if (s.isNew)
                      TextField(
                        key: const ValueKey('batch-name'),
                        controller: name,
                        onChanged: onName,
                        maxLength: 40,
                        maxLines: 1,
                        textCapitalization: TextCapitalization.words,
                        style: AppTextStyles.title.copyWith(color: white),
                        cursorColor: accent,
                        // The app theme fills inputs white; on the midnight
                        // hero that hid the (white) name completely.
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          counterText: '',
                          hintText: 'Jaise: Hall Road stock',
                          hintStyle: AppTextStyles.title.copyWith(color: white.withValues(alpha: 0.35)),
                          contentPadding: const EdgeInsets.only(top: 4, bottom: 6),
                          suffixIcon: Icon(LucideIcons.pencil, size: 16, color: white.withValues(alpha: 0.55)),
                          suffixIconConstraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                          border: UnderlineInputBorder(borderSide: BorderSide(color: white.withValues(alpha: 0.25))),
                          enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: white.withValues(alpha: 0.25)),
                          ),
                          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: accent, width: 1.6)),
                        ),
                      )
                    else
                      Text(
                        s.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(color: white),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: Space.md),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'IMEI',
                  value: Text('${s.rows.length}', style: _statStyle),
                ),
              ),
              Expanded(
                child: _Stat(
                  label: 'Checked',
                  value: Text('${s.checked}', style: _statStyle),
                ),
              ),
              Expanded(
                flex: 2,
                child: _Stat(
                  label: 'Total tax',
                  value: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: AnimatedRupees(s.totalTax.round(), style: _statStyle),
                  ),
                ),
              ),
            ],
          ),
          if (s.running) ...[
            const SizedBox(height: Space.md),
            Container(
              padding: const EdgeInsets.all(Space.sm),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.16), borderRadius: Radii.lgAll),
              child: Row(
                children: [
                  ProgressRing(
                    value: s.progress,
                    size: 52,
                    stroke: 5,
                    color: accent,
                    track: white.withValues(alpha: 0.18),
                    child: Text(
                      '${s.done}/${s.total}',
                      style: AppTextStyles.micro.copyWith(color: white, letterSpacing: 0),
                    ),
                  ),
                  const SizedBox(width: Space.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            PulseDot(color: accent, size: 7),
                            Flexible(
                              child: Text(
                                s.stopping ? 'Ruk raha hai…' : 'Chal raha hai',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodyStrong.copyWith(color: white),
                              ),
                            ),
                          ],
                        ),
                        StatusLine(
                          s.activeRow == null
                              ? 'WeBOC se tax la rahe hain…'
                              : '${Imei.mask(s.activeRow!.imei)} check ho raha hai…',
                          color: white.withValues(alpha: 0.75),
                          textAlign: TextAlign.start,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ).reveal(context),
          ],
          const SizedBox(height: Space.md),
          if (s.running)
            PrimaryButton(
              label: 'Rokein',
              icon: LucideIcons.squareStop,
              tone: ButtonTone.ink,
              loading: s.stopping,
              onPressed: onStop,
            )
          else
            PrimaryButton(
              label: 'Sab check karein',
              icon: LucideIcons.listChecks,
              tone: ButtonTone.light,
              onPressed: s.toRun > 0 ? onRun : null,
            ),
        ],
      ),
    );
  }

  static final _statStyle = AppTextStyles.moneySm.copyWith(color: AppColors.white);
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final Widget value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        label.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.micro.copyWith(color: AppColors.white.withValues(alpha: 0.65)),
      ),
      const SizedBox(height: 2),
      value,
    ],
  );
}

class _ManualAdd extends StatelessWidget {
  const _ManualAdd({required this.controller, required this.shake, required this.onAdd});
  final TextEditingController controller;
  final int shake;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Shake(
            trigger: shake == 0 ? null : shake,
            child: TextField(
              key: const ValueKey('batch-manual-field'),
              controller: controller,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(15)],
              onSubmitted: (_) => onAdd(),
              style: AppTextStyles.imei.copyWith(color: p.text),
              decoration: InputDecoration(
                hintText: '15 digit IMEI',
                hintStyle: AppTextStyles.body.copyWith(color: p.textTertiary),
                filled: true,
                fillColor: p.fill,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                border: const OutlineInputBorder(borderRadius: Radii.mdAll, borderSide: BorderSide.none),
              ),
            ),
          ),
          const SizedBox(height: 6),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, _) {
              final valid = Imei.isValid(v.text);
              return Text(
                valid ? 'Valid IMEI' : (Imei.hint(v.text) ?? '*#06# dial karein, IMEI screen par aa jayega.'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(color: valid ? p.approved.text : p.textSecondary),
              );
            },
          ),
          const SizedBox(height: Space.sm),
          PrimaryButton(label: 'Add karein', icon: LucideIcons.plus, tone: ButtonTone.ink, onPressed: onAdd),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({super.key, required this.record, required this.active, required this.onTap, required this.onRetry});

  final CheckRecord record;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final r = record;
    final noTax = r.dutyStatus == DutyStatus.found && (r.totalPkr ?? 0) <= 0;
    final (Tone tone, String chip, IconData icon) = switch (r.dutyStatus) {
      _ when active => (p.brand, 'Checking', LucideIcons.loader),
      DutyStatus.pending => (p.unknown, 'Pending', LucideIcons.clock),
      DutyStatus.found when noTax => (p.approved, 'No tax', LucideIcons.circleCheck),
      DutyStatus.found => (p.taxDue, 'Tax found', LucideIcons.receipt),
      DutyStatus.notFound => (p.unknown, 'No record', LucideIcons.searchX),
      DutyStatus.failed => (p.blocked, 'Failed', LucideIcons.circleAlert),
    };
    final waiting = active || r.dutyStatus == DutyStatus.pending;
    final subtitle = switch (r.dutyStatus) {
      DutyStatus.pending => 'Check ka intezar',
      DutyStatus.found => r.deviceName ?? 'Device ka naam nahi mila',
      DutyStatus.notFound => 'WeBOC par record nahi mila',
      DutyStatus.failed => 'Check nahi ho saka',
    };

    return AppCard(
      onTap: onTap,
      semanticLabel: 'IMEI ${r.imei}, $chip',
      padding: const EdgeInsets.all(Space.sm),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(Radii.sm),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tone.tint, Color.alphaBlend(tone.solid.withValues(alpha: 0.12), tone.tint)],
              ),
              border: Border.all(color: tone.solid.withValues(alpha: 0.18)),
            ),
            child: Icon(icon, size: 20, color: tone.solid),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    Imei.format(r.imei),
                    maxLines: 1,
                    style: AppTextStyles.imei.copyWith(color: p.text, fontSize: 15),
                  ),
                ),
                const SizedBox(height: 3),
                if (active)
                  const Skeleton(width: 120, height: 10)
                else
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.caption.copyWith(color: p.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: Space.xs),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 124),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: tone.tint, borderRadius: BorderRadius.circular(Radii.pill)),
                  child: Text(
                    chip,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.micro.copyWith(color: tone.text),
                  ),
                ).pop(context),
                const SizedBox(height: 4),
                if (waiting)
                  const Skeleton(width: 56, height: 14)
                else if (r.dutyStatus == DutyStatus.found)
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      formatPkr(r.totalPkr ?? 0),
                      style: AppTextStyles.moneySm.copyWith(color: p.text, fontSize: 15),
                    ),
                  )
                else if (r.dutyStatus == DutyStatus.failed)
                  IconDisc(
                    key: ValueKey('batch-retry-${r.id}'),
                    icon: LucideIcons.rotateCcw,
                    size: 30,
                    onTap: onRetry,
                    semanticLabel: AppStrings.retry,
                  )
                else
                  const SizedBox(height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmDelete extends StatelessWidget {
  const _ConfirmDelete({required this.count, required this.name});
  final int count;
  final String name;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Dialog(
      backgroundColor: p.surfaceRaised,
      shape: const RoundedRectangleBorder(borderRadius: Radii.xlAll),
      child: Padding(
        padding: const EdgeInsets.all(Space.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.blocked.tint, shape: BoxShape.circle),
              child: Icon(LucideIcons.trash2, color: p.blocked.solid),
            ).pop(context),
            const SizedBox(height: Space.md),
            Text(
              'Batch delete karein?',
              textAlign: TextAlign.center,
              style: AppTextStyles.headline.copyWith(color: p.text),
            ),
            const SizedBox(height: Space.xxs),
            Text(
              '"$name" ke $count IMEI history se hat jayenge. Ye wapas nahi aayenge.',
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: p.textSecondary),
            ),
            const SizedBox(height: Space.lg),
            GhostButton(
              key: const ValueKey('batch-delete-confirm'),
              label: 'Delete karein',
              icon: LucideIcons.trash2,
              color: p.blocked.solid,
              onPressed: () => Navigator.of(context).pop(true),
            ),
            const SizedBox(height: Space.xs),
            PrimaryButton(label: 'Rehne dein', tone: ButtonTone.ink, onPressed: () => Navigator.of(context).pop(false)),
          ],
        ),
      ),
    );
  }
}

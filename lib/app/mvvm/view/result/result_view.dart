import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../config/app_urls.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/animations/confetti.dart';
import '../../../custom_widgets/animations/sonar_rings.dart';
import '../../../custom_widgets/animations/stamp_drop.dart';
import '../../../custom_widgets/buttons/app_buttons.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/mascot/billo.dart';
import '../../../custom_widgets/surfaces/app_card.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../../repository/check_repository.dart';
import '../../../services/link_service.dart';
import '../../model/check_record.dart';
import '../../model/imei.dart';
import '../../model/pta_status.dart';
import '../../model/result.dart';
import '../../view_model/history/history_view_model.dart';
import '../../view_model/result/result_view_model.dart';

/// One check's answer (spec §5.5): status hero with stamp and Billo, WeBOC
/// tax, device, note, actions, sources.
class ResultView extends ConsumerWidget {
  const ResultView({super.key, required this.recordId});
  final int recordId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final rec = ref.watch(recordProvider(recordId));
    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        bottom: false,
        child: rec.when(
          loading: () => const Center(child: LoadingView(status: 'Result khul raha hai…')),
          error: (e, _) => ErrorView(message: 'Result nahi khul saka.', onRetry: () => ref.invalidate(recordProvider)),
          data: (r) => r == null
              ? Column(
                  children: [
                    const _TopBar(record: null),
                    Expanded(
                      child: EmptyView(
                        title: 'Yeh check ab history mein nahi',
                        message: 'Shayad delete ho gaya. Naya check karein.',
                        actionLabel: 'Home',
                        onAction: () => context.go(AppRoutes.home),
                      ),
                    ),
                  ],
                )
              : _Body(record: r),
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.record});
  final CheckRecord? record;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.xs),
      child: Row(
        children: [
          IconDisc(
            icon: LucideIcons.chevronLeft,
            semanticLabel: 'Wapas',
            onTap: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
          ),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text('Result', style: AppTextStyles.headline.copyWith(color: p.text)),
          ),
          if (record != null)
            IconDisc(
              icon: LucideIcons.share2,
              semanticLabel: 'Share card',
              onTap: () => context.push(AppRoutes.share(record!.id)),
            ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.record});
  final CheckRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gutter = Space.gutter(context);
    final ui = ref.watch(resultViewModelProvider(record.id));
    return Column(
      children: [
        _TopBar(record: record),
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: Space.contentMaxWidth),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  gutter,
                  Space.xs,
                  gutter,
                  MediaQuery.paddingOf(context).bottom + Space.xxl,
                ),
                children: [
                  _StatusHero(record: record, ui: ui),
                  const SizedBox(height: Space.md),
                  if (record.ptaStatus?.isBad ?? false) ...[
                    _Warning(status: record.ptaStatus!).reveal(context, index: 1),
                    const SizedBox(height: Space.md),
                  ],
                  if (ui.ptaFailure != null) ...[
                    _Fallbacks(imei: record.imei, failure: ui.ptaFailure!).reveal(context, index: 1),
                    const SizedBox(height: Space.md),
                  ],
                  _TaxCard(record: record, busy: ui.dutyBusy).reveal(context, index: 2),
                  const SizedBox(height: Space.md),
                  _DeviceCard(record: record).reveal(context, index: 3),
                  const SizedBox(height: Space.md),
                  _NoteCard(record: record).reveal(context, index: 4),
                  const SizedBox(height: Space.lg),
                  _Actions(record: record, ui: ui).reveal(context, index: 5),
                  const SizedBox(height: Space.lg),
                  Text(
                    'Source: Pakistan Customs (WeBOC), PTA DIRBS. Hum PTA ki app nahi.',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.caption.copyWith(color: context.palette.textTertiary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Status hero: gradient in the status colour, stamp drop, Billo mood,
/// confetti on Approved. Before DIRBS: a cobalt "PTA status check karein" card.
class _StatusHero extends ConsumerWidget {
  const _StatusHero({required this.record, required this.ui});
  final CheckRecord record;
  final ResultUi ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final status = record.ptaStatus;
    final vm = ref.read(resultViewModelProvider(record.id).notifier);

    if (status == null) {
      return HeroCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AGLA QADAM', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
                  const SizedBox(height: Space.xxs),
                  Text('PTA status check karein', style: AppTextStyles.title.copyWith(color: AppColors.white)),
                  const SizedBox(height: Space.xxs),
                  Text(
                    'PTA ki site khulegi. Captcha aap khud tick karein — 20 second ka kaam.',
                    style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.82)),
                  ),
                  const SizedBox(height: Space.md),
                  PrimaryButton(
                    key: const Key('ptaButton'),
                    label: 'PTA status dekhein',
                    icon: LucideIcons.shieldQuestion,
                    tone: ButtonTone.light,
                    loading: ui.ptaBusy,
                    onPressed: () => vm.checkPta(context, record.imei),
                  ),
                ],
              ),
            ),
            const SizedBox(width: Space.xs),
            Billo(mood: ui.ptaBusy ? BilloMood.thinking : BilloMood.idle, size: 84),
          ],
        ),
      ).reveal(context);
    }

    final tone = ptaTone(p, status);
    final colors = switch (status) {
      PtaStatus.approved => const [Color(0xFF34C77B), Color(0xFF16A34A), Color(0xFF0E7A37)],
      PtaStatus.validUnregistered => const [Color(0xFFF5A524), Color(0xFFD97706), Color(0xFFA85404)],
      PtaStatus.unknown => const [Color(0xFF8792AB), Color(0xFF64708A), Color(0xFF4A5470)],
      _ => const [Color(0xFFF05252), Color(0xFFDC2626), Color(0xFFA51B1B)],
    };
    final when = record.ptaCheckedAt == null ? '' : DateFormat('d MMM, h:mm a').format(record.ptaCheckedAt!);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: Motion.reduced(context) ? 1 : 0.92, end: 1),
      duration: Motion.slow,
      curve: Motion.spring,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            key: const Key('statusHero'),
            padding: const EdgeInsets.all(Space.lg),
            decoration: BoxDecoration(
              borderRadius: Radii.xlAll,
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors),
              boxShadow: [
                BoxShadow(color: tone.solid.withValues(alpha: 0.35), blurRadius: 28, offset: const Offset(0, 14)),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PTA STATUS',
                        style: AppTextStyles.micro.copyWith(color: AppColors.white.withValues(alpha: 0.85)),
                      ),
                      const SizedBox(height: Space.xs),
                      if (status.stamp.isNotEmpty)
                        SizedBox(
                          height: 64,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: SonarRings(
                              key: ValueKey('rings${ui.stampTick}'),
                              size: 120,
                              inner: 40,
                              color: AppColors.white,
                              rings: 2,
                              maxAlpha: 0.3,
                              child: StampDrop(
                                key: ValueKey('stamp${ui.stampTick}'),
                                text: status.stamp,
                                color: AppColors.white,
                                delay: const Duration(milliseconds: 250),
                              ),
                            ),
                          ),
                        )
                      else
                        Text('Pata nahi chala', style: AppTextStyles.title.copyWith(color: AppColors.white)),
                      const SizedBox(height: Space.sm),
                      Text(
                        record.ptaMessage ?? '',
                        style: AppTextStyles.body.copyWith(color: AppColors.white, fontWeight: FontWeight.w600),
                      ),
                      if (when.isNotEmpty) ...[
                        const SizedBox(height: Space.xxs),
                        Text(
                          'PTA DIRBS · $when',
                          style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.75)),
                        ),
                      ],
                    ],
                  ),
                ),
                Billo(mood: status.mood, size: 92),
              ],
            ),
          ),
          if (status == PtaStatus.approved)
            Positioned.fill(
              child: IgnorePointer(child: Confetti(key: ValueKey('c${ui.stampTick}'), play: true)),
            ),
        ],
      ),
    );
  }
}

class _Warning extends StatelessWidget {
  const _Warning({required this.status});
  final PtaStatus status;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final t = p.blocked;
    final (title, body) = switch (status) {
      PtaStatus.cloned => (
        'Yeh phone mat khareedein',
        'Is IMEI ki copy kisi aur phone mein bhi chal rahi hai. Aisa phone kabhi bhi block ho sakta hai.',
      ),
      PtaStatus.nonCompliant => (
        'Yeh phone block hone wala hai',
        'PTA ke mutabiq yeh device compliant nahi. Register karna ho to guide dekhein.',
      ),
      PtaStatus.fraud => ('Fraud ka shuba', 'Is IMEI par fraud ka nishaan hai. Lene se pehle PTA se tasdeeq karein.'),
      _ => ('Phone blocked hai', 'Chori ya gum shuda phone ho sakta hai. Bechne wale se raseed aur dabba maangein.'),
    };
    return Container(
      padding: const EdgeInsets.all(Space.md),
      decoration: BoxDecoration(color: t.tint, borderRadius: Radii.lgAll),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(LucideIcons.triangleAlert, color: t.solid, size: 20),
              const SizedBox(width: Space.xs),
              Expanded(
                child: Text(title, style: AppTextStyles.bodyStrong.copyWith(color: t.text)),
              ),
            ],
          ),
          const SizedBox(height: Space.xxs),
          Text(body, style: AppTextStyles.body.copyWith(color: t.text)),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              _SmallButton(
                icon: LucideIcons.bookOpen,
                label: 'Register kaise karein',
                color: t.text,
                onTap: () => context.push(AppRoutes.guide),
              ),
              _SmallButton(
                icon: LucideIcons.messageSquareWarning,
                label: 'PTA complaint',
                color: t.text,
                onTap: () => LinkService.open(AppUrls.ptaComplaint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Fallbacks extends StatelessWidget {
  const _Fallbacks({required this.imei, required this.failure});
  final String imei;
  final Failure failure;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dvs = defaultTargetPlatform == TargetPlatform.iOS ? AppUrls.dvsIos : AppUrls.dvsAndroid;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(failure.message, style: AppTextStyles.body.copyWith(color: p.text)),
          const SizedBox(height: Space.sm),
          Wrap(
            spacing: Space.xs,
            runSpacing: Space.xs,
            children: [
              _SmallButton(
                key: const Key('sms8484'),
                icon: LucideIcons.messageCircle,
                label: 'SMS 8484',
                color: p.primaryText,
                onTap: () => LinkService.open('sms:8484?body=$imei'),
              ),
              _SmallButton(
                key: const Key('dvsApp'),
                icon: LucideIcons.smartphone,
                label: 'PTA DVS app',
                color: p.primaryText,
                onTap: () => LinkService.open(dvs),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// When the duty was fetched from WeBOC; null when not cached.
final _dutyFetchedAtProvider = FutureProvider.autoDispose.family<DateTime?, (String, DateTime)>(
  (ref, key) => ref.watch(checkRepositoryProvider).dutyFetchedAt(key.$1),
);

/// "Purana result · 2 ghante pehle" when the shown duty came from the cache
/// (fetched well before this record was saved), e.g. offline (spec §8).
class _StaleBadge extends ConsumerWidget {
  const _StaleBadge({required this.record});
  final CheckRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fetched = ref.watch(_dutyFetchedAtProvider((record.imei, record.updatedAt))).value;
    if (fetched == null || record.updatedAt.difference(fetched) < const Duration(minutes: 1)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: Space.xxs),
      child: Container(
        key: const Key('staleBadge'),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(Radii.pill),
        ),
        child: Text(
          'Purana result · ${relativeTime(fetched)}',
          style: AppTextStyles.caption.copyWith(color: AppColors.white, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _TaxCard extends ConsumerWidget {
  const _TaxCard({required this.record, required this.busy});
  final CheckRecord record;
  final bool busy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final vm = ref.read(resultViewModelProvider(record.id).notifier);
    final Widget body = switch (record.dutyStatus) {
      DutyStatus.found => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (record.totalPkr != null)
            AnimatedRupees(record.totalPkr!.round(), style: AppTextStyles.money.copyWith(color: AppColors.white))
          else
            Text(record.totalText ?? '', style: AppTextStyles.moneySm.copyWith(color: AppColors.white)),
          const SizedBox(height: Space.xxs),
          Text(
            'WeBOC: ${record.totalText ?? ''}',
            style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.7)),
          ),
          _StaleBadge(record: record),
          const SizedBox(height: Space.xxs),
          Text(
            'Der se register karne par jurmana bhi lag sakta hai.',
            style: AppTextStyles.caption.copyWith(color: AppColors.white.withValues(alpha: 0.7)),
          ),
        ],
      ),
      DutyStatus.notFound => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('WeBOC par record nahi mila', style: AppTextStyles.headline.copyWith(color: AppColors.white)),
          const SizedBox(height: Space.xxs),
          Text(
            'Model aur qeemat se calculator andaza laga sakta hai.',
            style: AppTextStyles.body.copyWith(color: AppColors.white.withValues(alpha: 0.75)),
          ),
          const SizedBox(height: Space.sm),
          PrimaryButton(
            key: const Key('openCalculator'),
            label: 'Calculator kholein',
            icon: LucideIcons.calculator,
            tone: ButtonTone.mint,
            expand: false,
            onPressed: () => context.push(AppRoutes.calculator),
          ),
        ],
      ),
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tax abhi nahi mila', style: AppTextStyles.headline.copyWith(color: AppColors.white)),
          const SizedBox(height: Space.sm),
          PrimaryButton(
            label: 'Dobara try karein',
            icon: LucideIcons.refreshCw,
            tone: ButtonTone.mint,
            expand: false,
            loading: busy,
            onPressed: vm.recheckDuty,
          ),
        ],
      ),
    };
    return Container(
      padding: const EdgeInsets.all(Space.lg),
      decoration: BoxDecoration(
        color: p.isDark ? p.surfaceRaised : AppColors.ink,
        borderRadius: Radii.xlAll,
        border: p.isDark ? Border.all(color: p.border) : null,
        boxShadow: Elevation.soft(p.isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('PTA TAX · WEBOC', style: AppTextStyles.micro.copyWith(color: AppColors.mint)),
              const Spacer(),
              if (busy) const PulseDot(color: AppColors.mint, size: 6),
            ],
          ),
          const SizedBox(height: Space.xs),
          body,
        ],
      ),
    );
  }
}

class _DeviceCard extends StatelessWidget {
  const _DeviceCard({required this.record});
  final CheckRecord record;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final d = record.device;
    Widget row(String k, String? v, {Widget? trailing}) => v == null || v.trim().isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 104,
                  child: Text(k, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                ),
                Expanded(
                  child: Text(v, style: AppTextStyles.body.copyWith(color: p.text)),
                ),
                ?trailing,
              ],
            ),
          );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(record.deviceName ?? 'Device', style: AppTextStyles.headline.copyWith(color: p.text)),
          const SizedBox(height: Space.xs),
          row(
            'IMEI',
            Imei.mask(record.imei),
            trailing: InkWell(
              onTap: () => LinkService.copy(record.imei, what: 'IMEI'),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(LucideIcons.copy, size: 16, color: p.textTertiary),
              ),
            ),
          ),
          row('Manufacturer', d?.manufacturer),
          row('Model', d?.model),
          row('Type', d?.productDescription),
          row('PTA', record.ptaStatus?.label),
          row('Checked', DateFormat('d MMM yyyy, h:mm a').format(record.updatedAt)),
        ],
      ),
    );
  }
}

/// Owns its controller so it lives until the dialog's exit animation ends.
class _NoteDialog extends StatefulWidget {
  const _NoteDialog({required this.initial});
  final String initial;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  late final _c = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Note'),
    content: TextField(
      key: const Key('noteField'),
      controller: _c,
      autofocus: true,
      maxLength: 200,
      maxLines: 3,
      decoration: const InputDecoration(hintText: 'Ali bhai ka phone, 25k'),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Rehne dein')),
      FilledButton(onPressed: () => Navigator.pop(context, _c.text), child: const Text('Save')),
    ],
  );
}

class _NoteCard extends ConsumerWidget {
  const _NoteCard({required this.record});
  final CheckRecord record;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final vm = ref.read(resultViewModelProvider(record.id).notifier);
    final saved = await showDialog<String>(
      context: context,
      builder: (_) => _NoteDialog(initial: record.note ?? ''),
    );
    if (saved != null) await vm.saveNote(saved);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.palette;
    final has = record.note?.isNotEmpty ?? false;
    return AppCard(
      onTap: () => _edit(context, ref),
      semanticLabel: has ? 'Note badlein' : 'Note likhein',
      child: Row(
        children: [
          Icon(LucideIcons.notebookPen, color: p.primaryText, size: 20),
          const SizedBox(width: Space.sm),
          Expanded(
            child: Text(
              has ? record.note! : 'Note likhein (jaise "Ali bhai ka phone, 25k")',
              style: AppTextStyles.body.copyWith(color: has ? p.text : p.textTertiary),
            ),
          ),
          Icon(has ? LucideIcons.pencil : LucideIcons.plus, size: 18, color: p.textTertiary),
        ],
      ),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.record, required this.ui});
  final CheckRecord record;
  final ResultUi ui;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vm = ref.read(resultViewModelProvider(record.id).notifier);
    return Column(
      spacing: Space.sm,
      children: [
        PrimaryButton(
          key: const Key('shareButton'),
          label: 'WhatsApp par share karein',
          icon: LucideIcons.share2,
          onPressed: () => context.push(AppRoutes.share(record.id)),
        ),
        Row(
          spacing: Space.sm,
          children: [
            Expanded(
              child: GhostButton(
                label: record.ptaStatus == null ? 'Tax dobara' : 'PTA dobara',
                icon: LucideIcons.refreshCw,
                onPressed: record.ptaStatus == null ? vm.recheckDuty : () => vm.checkPta(context, record.imei),
              ),
            ),
            Expanded(
              child: GhostButton(
                key: const Key('guideButton'),
                label: 'Register guide',
                icon: LucideIcons.bookOpen,
                onPressed: () => context.push(AppRoutes.guide),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({super.key, required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 16, color: color),
    label: Text(
      label,
      style: AppTextStyles.caption.copyWith(color: color, fontWeight: FontWeight.w700),
    ),
    style: OutlinedButton.styleFrom(
      side: BorderSide(color: color.withValues(alpha: 0.35)),
      shape: const StadiumBorder(),
      minimumSize: const Size(0, 40),
    ),
  );
}

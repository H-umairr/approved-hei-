import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_routes.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../custom_widgets/animations/app_animations.dart';
import '../../../custom_widgets/buttons/pressable.dart';
import '../../../custom_widgets/feedback/states.dart';
import '../../../custom_widgets/icons3d/icon_3d.dart';
import '../../../custom_widgets/navigation/page_scaffold.dart';
import '../../../custom_widgets/surfaces/check_tile.dart';
import '../../model/check_record.dart';
import '../../view_model/history/history_view_model.dart';

/// History (spec §4): search by IMEI, model or note; status filters; swipe to
/// delete with Undo; batch checks grouped under their batch.
class HistoryView extends ConsumerStatefulWidget {
  const HistoryView({super.key});

  @override
  ConsumerState<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<HistoryView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = ref.watch(historyViewModelProvider);
    final vm = ref.read(historyViewModelProvider.notifier);
    final list = ref.watch(filteredHistoryProvider);
    final all = ref.watch(historyStreamProvider).value ?? const [];
    final batches = {for (final b in ref.watch(batchesStreamProvider).value ?? const <Batch>[]) b.id: b};

    Widget state(Widget child) => SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(top: Space.xl),
        child: child,
      ),
    );

    final search = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const Key('historySearch'),
          controller: _search,
          onChanged: vm.search,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'IMEI, model ya note se dhoondein',
            prefixIcon: Icon(LucideIcons.search, size: 18, color: p.textTertiary),
            suffixIcon: q.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Saaf karein',
                    icon: Icon(LucideIcons.x, size: 18, color: p.textTertiary),
                    onPressed: () {
                      _search.clear();
                      vm.search('');
                    },
                  ).pop(context, from: 0.7),
            filled: true,
            fillColor: p.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: Space.md, vertical: 13),
          ),
        ),
        const SizedBox(height: Space.sm),
        SizedBox(
          height: 36,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              for (final (i, f) in HistoryFilter.values.indexed)
                Padding(
                  padding: const EdgeInsets.only(right: Space.xs),
                  child: _FilterChip(
                    label: f.label,
                    selected: q.filter == f,
                    onTap: () => vm.filter(f),
                  ).pop(context, delay: Motion.stagger * i),
                ),
            ],
          ),
        ),
      ],
    );

    final List<Widget> body = list.when(
      loading: () => [
        SliverList.list(
          children: [
            for (var i = 0; i < 4; i++) const Padding(padding: EdgeInsets.only(bottom: 8), child: SkeletonCard()),
          ],
        ),
      ],
      error: (e, _) => [
        state(ErrorView(message: 'History nahi khul saki.', onRetry: () => ref.invalidate(historyStreamProvider))),
      ],
      data: (records) {
        if (all.isEmpty) {
          return [
            state(
              EmptyView(
                title: 'Abhi koi check nahi',
                message: 'Pehla IMEI check karein — har result yahan save hoga.',
                actionLabel: 'Check karein',
                icon: LucideIcons.search,
                onAction: () => context.go(AppRoutes.home),
              ),
            ),
          ];
        }
        if (records.isEmpty) {
          return [state(const EmptyView(title: 'Kuch nahi mila', message: 'Doosra lafz ya filter try karein.'))];
        }
        final items = _group(records, batches);
        return [
          SliverList.builder(
            itemCount: items.length,
            itemBuilder: (context, i) => Padding(
              key: items[i].key,
              padding: const EdgeInsets.only(bottom: Space.xs),
              child: items[i].reveal(context, index: i.clamp(0, 10)),
            ),
          ),
        ];
      },
    );

    return AppSliverPage(
      title: 'History',
      subtitle: all.isEmpty ? 'Har check yahan save hota hai' : '${all.length} checks · sirf aap ke phone par',
      showBack: false,
      bottom: all.isEmpty ? null : search,
      slivers: body,
    );
  }

  /// Single checks as tiles; each batch once, as a group card, where its first record falls.
  List<Widget> _group(List<CheckRecord> records, Map<int, Batch> batches) {
    final out = <Widget>[];
    final seen = <int>{};
    for (final r in records) {
      final b = r.batchId == null ? null : batches[r.batchId];
      if (b != null) {
        if (seen.add(b.id)) {
          out.add(
            _BatchCard(
              key: ValueKey('batch-${b.id}'),
              batch: b,
              records: [
                for (final x in records)
                  if (x.batchId == b.id) x,
              ],
            ),
          );
        }
        continue;
      }
      out.add(
        Dismissible(
          key: ValueKey('check-${r.id}'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: Space.lg),
            decoration: BoxDecoration(color: context.palette.blocked.solid, borderRadius: Radii.lgAll),
            child: const Icon(LucideIcons.trash2, color: AppColors.white),
          ),
          onDismissed: (_) => ref.read(historyViewModelProvider.notifier).delete(r.id),
          child: CheckTile(record: r, onTap: () => context.push(AppRoutes.result(r.id))),
        ),
      );
    }
    return out;
  }
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({super.key, required this.batch, required this.records});
  final Batch batch;
  final List<CheckRecord> records;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final done = records.where((r) => r.dutyStatus != DutyStatus.pending).length;
    return Pressable(
      onTap: () => context.push(AppRoutes.batchOf(batch.id)),
      semanticLabel: 'Batch ${batch.name}',
      child: Container(
        padding: const EdgeInsets.all(Space.sm),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: Radii.lgAll,
          border: Border.all(color: p.border),
        ),
        child: Row(
          children: [
            const Icon3D(Icon3DKind.boxes, size: 44),
            const SizedBox(width: Space.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(batch.name, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                  Text(
                    '${records.length} phones · $done checked · ${relativeTime(batch.createdAt)}',
                    style: AppTextStyles.caption.copyWith(color: p.textSecondary),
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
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
    );
  }
}

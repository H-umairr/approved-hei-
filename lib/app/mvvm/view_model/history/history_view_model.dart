import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/check_repository.dart';
import '../../model/check_record.dart';
import '../../model/pta_status.dart';

/// Every saved check, newest first, live from the database.
final historyStreamProvider = StreamProvider<List<CheckRecord>>(
  (ref) => ref.watch(checkRepositoryProvider).watchHistory(),
);

/// Batches by id, for group headers.
final batchesStreamProvider = StreamProvider<List<Batch>>((ref) => ref.watch(checkRepositoryProvider).watchBatches());

/// History filters.
enum HistoryFilter {
  all('Sab'),
  approved('Approved'),
  taxDue('Tax baqi'),
  problem('Masla'),
  notChecked('PTA baqi');

  const HistoryFilter(this.label);
  final String label;

  bool accepts(CheckRecord r) => switch (this) {
    all => true,
    approved => r.ptaStatus == PtaStatus.approved,
    taxDue => r.ptaStatus == PtaStatus.validUnregistered,
    problem => r.ptaStatus?.isBad ?? false,
    notChecked => r.ptaStatus == null,
  };
}

@immutable
class HistoryQuery {
  const HistoryQuery({this.text = '', this.filter = HistoryFilter.all});
  final String text;
  final HistoryFilter filter;
}

class HistoryViewModel extends Notifier<HistoryQuery> {
  @override
  HistoryQuery build() => const HistoryQuery();

  void search(String text) => state = HistoryQuery(text: text, filter: state.filter);
  void filter(HistoryFilter f) => state = HistoryQuery(text: state.text, filter: f);

  /// Deletes with an Undo snackbar (journey 25).
  Future<void> delete(int id) async {
    final repo = ref.read(checkRepositoryProvider);
    final gone = await repo.delete(id);
    if (gone == null) return;
    'Check delete ho gaya'.showInfo(actionLabel: 'Undo', onAction: () => repo.restore(gone));
  }
}

final historyViewModelProvider = NotifierProvider<HistoryViewModel, HistoryQuery>(HistoryViewModel.new);

/// History after search + filter.
final filteredHistoryProvider = Provider<AsyncValue<List<CheckRecord>>>((ref) {
  final q = ref.watch(historyViewModelProvider);
  return ref
      .watch(historyStreamProvider)
      .whenData(
        (all) => [
          for (final r in all)
            if (q.filter.accepts(r) && CheckRepository.matches(r, q.text)) r,
        ],
      );
});

/// One record, live (result screen).
final recordProvider = StreamProvider.family<CheckRecord?, int>(
  (ref, id) => ref.watch(checkRepositoryProvider).watchRecord(id),
);

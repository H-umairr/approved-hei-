import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/check_repository.dart';
import '../../../services/haptic_service.dart';
import '../../../services/sound_service.dart';
import '../../model/check_record.dart';
import '../../model/imei.dart';
import '../shell/shell_view_model.dart';

@immutable
class BatchState {
  const BatchState({
    this.batchId,
    this.name = '',
    this.rows = const [],
    this.loading = false,
    this.error,
    this.running = false,
    this.stopping = false,
    this.done = 0,
    this.total = 0,
    this.active,
    this.manualShake = 0,
  });

  /// Null until the first IMEI is added to a new batch.
  final int? batchId;
  final String name;
  final List<CheckRecord> rows;
  final bool loading;
  final String? error;

  /// "Sab check karein" is going through the rows.
  final bool running;
  final bool stopping;
  final int done;
  final int total;

  /// Row being looked up right now (run or retry).
  final int? active;
  final int manualShake;

  bool get isNew => batchId == null;
  double get progress => total == 0 ? 0 : done / total;

  int get checked => rows.where((r) => r.dutyStatus == DutyStatus.found || r.dutyStatus == DutyStatus.notFound).length;

  /// Rows "Sab check karein" would look up.
  int get toRun => rows.where((r) => r.dutyStatus == DutyStatus.pending || r.dutyStatus == DutyStatus.failed).length;

  double get totalTax => rows.fold(0, (sum, r) => r.dutyStatus == DutyStatus.found ? sum + (r.totalPkr ?? 0) : sum);

  CheckRecord? get activeRow {
    for (final r in rows) {
      if (r.id == active) return r;
    }
    return null;
  }

  BatchState copyWith({
    int? batchId,
    String? name,
    List<CheckRecord>? rows,
    bool? loading,
    String? error,
    bool clearError = false,
    bool? running,
    bool? stopping,
    int? done,
    int? total,
    int? active,
    bool clearActive = false,
    int? manualShake,
  }) => BatchState(
    batchId: batchId ?? this.batchId,
    name: name ?? this.name,
    rows: rows ?? this.rows,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    running: running ?? this.running,
    stopping: stopping ?? this.stopping,
    done: done ?? this.done,
    total: total ?? this.total,
    active: clearActive ? null : (active ?? this.active),
    manualShake: manualShake ?? this.manualShake,
  );
}

/// Shop batch scanning (spec §5.9): a named list of IMEIs, looked up one by
/// one through the shared 3 s WeBOC queue.
class BatchViewModel extends Notifier<BatchState> {
  BatchViewModel(this.batchId);

  /// The batch to open, or null for a new one.
  final int? batchId;

  CheckRepository get _repo => ref.read(checkRepositoryProvider);

  StreamSubscription<List<CheckRecord>>? _rowsSub;
  StreamSubscription<List<Batch>>? _nameSub;
  bool _stopRequested = false;

  /// "Batch 03/12".
  static String defaultName(DateTime d) =>
      'Batch ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';

  @override
  BatchState build() {
    ref.onDispose(() {
      _stopRequested = true;
      unawaited(_rowsSub?.cancel());
      unawaited(_nameSub?.cancel());
    });
    final id = batchId;
    if (id == null) return BatchState(name: defaultName(DateTime.now()));
    _watch(id);
    return BatchState(batchId: id, loading: true);
  }

  void _watch(int id) {
    unawaited(_rowsSub?.cancel());
    unawaited(_nameSub?.cancel());
    _rowsSub = _repo
        .watchBatch(id)
        .listen(
          (rows) {
            if (ref.mounted) state = state.copyWith(rows: rows, loading: false, clearError: true);
          },
          onError: (Object e) {
            if (ref.mounted) state = state.copyWith(loading: false, error: 'Batch load nahi ho saka.');
          },
        );
    _nameSub = _repo.watchBatches().listen((list) {
      if (!ref.mounted) return;
      for (final b in list) {
        if (b.id == id) {
          if (b.name != state.name) state = state.copyWith(name: b.name);
          return;
        }
      }
      state = state.copyWith(loading: false, error: 'Ye batch ab maujood nahi.');
    }, onError: (Object _) {});
  }

  /// Name for a new batch (ignored once it is saved).
  void setName(String name) {
    if (state.isNew) state = state.copyWith(name: name);
  }

  Future<int> _ensureBatch() async {
    final id = state.batchId;
    if (id != null) return id;
    final b = await _repo.createBatch(state.name);
    if (ref.mounted) {
      state = state.copyWith(batchId: b.id, name: b.name);
      _watch(b.id);
    }
    return b.id;
  }

  /// Adds scanned IMEIs as pending rows. Returns how many were new.
  Future<int> addImeis(List<String> imeis) async {
    final valid = [
      for (final i in imeis)
        if (Imei.isValid(Imei.clean(i))) Imei.clean(i),
    ];
    if (valid.isEmpty) return 0;
    try {
      final id = await _ensureBatch();
      var added = 0;
      for (final imei in valid) {
        if (await _repo.addPending(id, imei) != null) added++;
      }
      if (added > 0) {
        '$added IMEI list mein aa gaye'.showSuccess();
      } else {
        'Ye IMEI pehle se list mein hain'.showInfo();
      }
      return added;
    } catch (_) {
      'IMEI save nahi ho sake. Dobara try karein.'.showError();
      return 0;
    }
  }

  /// Adds a typed IMEI. False (and a shake) when it is not valid.
  Future<bool> addManual(String raw) async {
    final digits = Imei.clean(raw);
    if (!Imei.isValid(digits)) {
      state = state.copyWith(manualShake: state.manualShake + 1);
      unawaited(HapticService.error());
      return false;
    }
    return await addImeis([digits]) > 0;
  }

  /// Looks up every pending / failed row, one by one, until done or stopped.
  Future<void> runAll() async {
    if (state.running) return;
    final queue = [
      for (final r in state.rows)
        if (r.dutyStatus == DutyStatus.pending || r.dutyStatus == DutyStatus.failed) r.id,
    ];
    if (queue.isEmpty) {
      'Sab IMEI check ho chuke hain'.showInfo();
      return;
    }
    _stopRequested = false;
    state = state.copyWith(running: true, stopping: false, done: 0, total: queue.length);
    var failed = 0;
    for (final id in queue) {
      if (_stopRequested || !ref.mounted) break;
      state = state.copyWith(active: id);
      final r = await _repo.resolve(id);
      if (!ref.mounted) return;
      if (!r.isOk) failed++;
      state = state.copyWith(done: state.done + 1);
    }
    if (!ref.mounted) return;
    final stopped = _stopRequested;
    final done = state.done;
    state = state.copyWith(running: false, stopping: false, clearActive: true);
    if (done > 0) ref.read(historyBadgeProvider.notifier).show();
    if (stopped) {
      'Batch rok diya. $done IMEI check hue.'.showInfo();
    } else if (failed > 0) {
      '$failed IMEI check nahi ho sake. Dobara try karein.'.showWarning();
    } else {
      SoundService.play(Sfx.success);
      unawaited(HapticService.success());
      'Batch mukammal: $done IMEI check hue'.showSuccess();
    }
  }

  /// Stops after the row in flight.
  void stop() {
    if (!state.running) return;
    _stopRequested = true;
    state = state.copyWith(stopping: true);
  }

  /// Looks one failed row up again.
  Future<void> retry(int id) async {
    if (state.running || state.active != null) return;
    state = state.copyWith(active: id);
    final r = await _repo.resolve(id);
    if (!ref.mounted) return;
    state = state.copyWith(clearActive: true);
    final f = r.failureOrNull;
    if (f != null) f.message.showError();
  }

  /// Deletes the batch and its rows.
  Future<bool> deleteBatch() async {
    final id = state.batchId;
    if (id == null) return true;
    _stopRequested = true;
    await _rowsSub?.cancel();
    await _nameSub?.cancel();
    _rowsSub = null;
    _nameSub = null;
    try {
      await _repo.deleteBatch(id);
      'Batch delete ho gaya'.showSuccess();
      return true;
    } catch (_) {
      'Batch delete nahi ho saka.'.showError();
      if (ref.mounted) _watch(id);
      return false;
    }
  }
}

/// One view model per batch screen; the arg is the batch id (null = new).
final batchViewModelProvider = NotifierProvider.autoDispose.family<BatchViewModel, BatchState, int?>(
  BatchViewModel.new,
);

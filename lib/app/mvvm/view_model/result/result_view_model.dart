import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/apis/dirbs_bridge.dart';
import '../../../repository/check_repository.dart';
import '../../../services/haptic_service.dart';
import '../../model/pta_status.dart';
import '../../model/result.dart';

@immutable
class ResultUi {
  const ResultUi({this.ptaBusy = false, this.dutyBusy = false, this.ptaFailure, this.stampTick = 0});
  final bool ptaBusy;
  final bool dutyBusy;

  /// Last DIRBS failure, to show the SMS 8484 / DVS fallbacks inline.
  final Failure? ptaFailure;

  /// Bumps when a fresh PTA answer arrives so the stamp drops again.
  final int stampTick;

  ResultUi copyWith({bool? ptaBusy, bool? dutyBusy, Failure? ptaFailure, bool clearFailure = false, int? stampTick}) =>
      ResultUi(
        ptaBusy: ptaBusy ?? this.ptaBusy,
        dutyBusy: dutyBusy ?? this.dutyBusy,
        ptaFailure: clearFailure ? null : (ptaFailure ?? this.ptaFailure),
        stampTick: stampTick ?? this.stampTick,
      );
}

/// Actions on one result: PTA check through DIRBS, re-check duty, notes.
class ResultViewModel extends Notifier<ResultUi> {
  ResultViewModel(this.id);
  final int id;

  @override
  ResultUi build() => const ResultUi();

  CheckRepository get _repo => ref.read(checkRepositoryProvider);

  Future<void> checkPta(BuildContext context, String imei) async {
    if (state.ptaBusy) return;
    state = state.copyWith(ptaBusy: true, clearFailure: true);
    final res = await ref.read(dirbsBridgeProvider).check(context, imei);
    if (!ref.mounted) return;
    switch (res) {
      case Ok(:final value):
        final rec = await _repo.setPta(id, value);
        if (!ref.mounted) return;
        state = state.copyWith(ptaBusy: false, stampTick: state.stampTick + 1);
        final s = rec?.ptaStatus ?? PtaStatus.unknown;
        if (s == PtaStatus.approved) {
          HapticService.success();
        } else if (s.isBad) {
          HapticService.error();
        } else {
          HapticService.warning();
        }
      case Err(:final failure):
        state = state.copyWith(ptaBusy: false, ptaFailure: failure);
        failure.message.showWarning();
    }
  }

  Future<void> recheckDuty() async {
    if (state.dutyBusy) return;
    state = state.copyWith(dutyBusy: true);
    final res = await _repo.recheck(id);
    if (!ref.mounted) return;
    state = state.copyWith(dutyBusy: false);
    switch (res) {
      case Ok(:final value):
        (value.fromCache ? 'Internet nahi — purana result' : 'Tax dobara check ho gaya').showInfo();
      case Err(:final failure):
        failure.message.showError();
    }
  }

  Future<void> saveNote(String? note) async {
    await _repo.setNote(id, note);
    'Note save ho gaya'.showSuccess();
  }
}

final resultViewModelProvider = NotifierProvider.family<ResultViewModel, ResultUi, int>(ResultViewModel.new);

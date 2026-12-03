import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../custom_widgets/snackbars/app_snackbar.dart';
import '../../../repository/check_repository.dart';
import '../../../services/haptic_service.dart';
import '../../model/imei.dart';
import '../../model/result.dart';

@immutable
class CheckFlowState {
  const CheckFlowState({this.busy = false, this.status = '', this.invalidTick = 0, this.failure});

  final bool busy;

  /// Changing caption while a check runs.
  final String status;

  /// Bumps on every rejected input so the field can [Shake].
  final int invalidTick;

  /// Last failure (shown inline under the field too).
  final Failure? failure;

  CheckFlowState copyWith({
    bool? busy,
    String? status,
    int? invalidTick,
    Failure? failure,
    bool clearFailure = false,
  }) => CheckFlowState(
    busy: busy ?? this.busy,
    status: status ?? this.status,
    invalidTick: invalidTick ?? this.invalidTick,
    failure: clearFailure ? null : (failure ?? this.failure),
  );
}

/// Runs a check from typed, pasted or scanned IMEIs and hands back the new
/// history record id. Invalid input never reaches the network (journey 9).
class CheckFlowViewModel extends Notifier<CheckFlowState> {
  @override
  CheckFlowState build() => const CheckFlowState();

  CheckRepository get _repo => ref.read(checkRepositoryProvider);

  /// Rejects bad input with a shake + haptic; returns the clean digits or null.
  String? validate(String raw) {
    final digits = Imei.clean(raw);
    if (Imei.isValid(digits)) return digits;
    HapticService.error();
    state = state.copyWith(invalidTick: state.invalidTick + 1);
    (Imei.hint(digits) ?? '15 digit ka IMEI likhein').showWarning();
    return null;
  }

  /// Checks every IMEI (one or two) in order. Returns the first record id,
  /// or null when nothing could be checked. Failures become a snackbar.
  Future<int?> run(List<String> imeis) async {
    if (state.busy) return null;
    final valid = <String>{
      for (final raw in imeis)
        if (Imei.isValid(Imei.clean(raw))) Imei.clean(raw),
    }.toList();
    if (valid.isEmpty) {
      if (imeis.isNotEmpty) validate(imeis.first);
      return null;
    }
    state = state.copyWith(busy: true, status: 'WeBOC se tax la rahe hain…', clearFailure: true);
    int? firstId;
    Failure? lastFailure;
    for (var i = 0; i < valid.length; i++) {
      if (valid.length > 1) state = state.copyWith(status: 'IMEI ${i + 1} check ho raha hai…');
      switch (await _repo.check(valid[i])) {
        case Ok(:final value):
          firstId ??= value.id;
          if (value.fromCache && value.cachedAt != null && value.isStale) {
            'Internet nahi — purana result dikha rahe hain'.showWarning();
          }
        case Err(:final failure):
          lastFailure = failure;
      }
    }
    state = state.copyWith(busy: false, status: '', failure: firstId == null ? lastFailure : null);
    if (firstId == null && lastFailure != null) {
      lastFailure.message.showError();
    } else if (valid.length > 1 && firstId != null) {
      'Dono IMEI history mein save ho gaye'.showInfo();
    }
    return firstId;
  }

  void clearFailure() => state = state.copyWith(clearFailure: true);
}

final checkFlowProvider = NotifierProvider<CheckFlowViewModel, CheckFlowState>(CheckFlowViewModel.new);

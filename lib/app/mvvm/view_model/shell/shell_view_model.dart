import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The History tab's dot: shown after a batch finishes, cleared on opening History.
class HistoryBadge extends Notifier<bool> {
  @override
  bool build() => false;

  void show() => state = true;
  void clear() => state = false;
}

final historyBadgeProvider = NotifierProvider<HistoryBadge, bool>(HistoryBadge.new);

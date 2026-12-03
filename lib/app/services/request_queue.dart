import 'dart:async';

/// Runs jobs one at a time with at least [spacing] between their starts, so the
/// app never sends WeBOC more than one request every 3 s (spec §5.3).
class RequestQueue {
  RequestQueue({this.spacing = const Duration(seconds: 3), DateTime Function()? now, this.wait = _delay})
    : _now = now ?? DateTime.now;

  final Duration spacing;
  final DateTime Function() _now;

  /// Test seam for the pause between jobs.
  final Future<void> Function(Duration) wait;

  static Future<void> _delay(Duration d) => Future<void>.delayed(d);

  DateTime? _lastStart;
  Future<void> _tail = Future.value();
  int _pending = 0;

  /// Jobs waiting or running.
  int get pending => _pending;

  /// Starts of every job so far (for tests).
  final List<DateTime> starts = [];

  Future<T> add<T>(Future<T> Function() job) {
    _pending++;
    final done = Completer<T>();
    _tail = _tail.then((_) async {
      final last = _lastStart;
      if (last != null) {
        final gap = spacing - _now().difference(last);
        if (gap > Duration.zero) await wait(gap);
      }
      _lastStart = _now();
      starts.add(_lastStart!);
      try {
        done.complete(await job());
      } catch (e, s) {
        done.completeError(e, s);
      } finally {
        _pending--;
      }
    });
    return done.future;
  }
}

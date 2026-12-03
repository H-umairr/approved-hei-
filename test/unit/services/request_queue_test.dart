import 'package:approved_hai/app/services/request_queue.dart';
import 'package:flutter_test/flutter_test.dart';

/// A clock that only moves when the queue "waits" or a job takes time.
class FakeClock {
  DateTime now = DateTime(2026, 12, 3, 10);
  final waits = <Duration>[];

  Future<void> wait(Duration d) async {
    waits.add(d);
    now = now.add(d);
  }

  void advance(Duration d) => now = now.add(d);
}

void main() {
  late FakeClock clock;
  late RequestQueue queue;

  setUp(() {
    clock = FakeClock();
    queue = RequestQueue(now: () => clock.now, wait: clock.wait);
  });

  test('starts are at least 3 s apart', () async {
    final results = await Future.wait([for (var i = 0; i < 4; i++) queue.add(() async => i)]);
    expect(results, [0, 1, 2, 3]);
    expect(queue.starts, hasLength(4));
    for (var i = 1; i < queue.starts.length; i++) {
      expect(queue.starts[i].difference(queue.starts[i - 1]), greaterThanOrEqualTo(const Duration(seconds: 3)));
    }
    expect(clock.waits, everyElement(const Duration(seconds: 3)));
  });

  test('a slow job counts toward the gap', () async {
    await Future.wait([queue.add(() async => clock.advance(const Duration(seconds: 2))), queue.add(() async => 'b')]);
    expect(clock.waits, [const Duration(seconds: 1)]);
    expect(queue.starts[1].difference(queue.starts[0]), const Duration(seconds: 3));
  });

  test('no wait when the last start is long past', () async {
    await queue.add(() async => 1);
    clock.advance(const Duration(seconds: 10));
    await queue.add(() async => 2);
    expect(clock.waits, isEmpty);
  });

  test('errors propagate to the caller and do not stop the queue', () async {
    final failing = queue.add<int>(() async => throw StateError('boom'));
    final after = queue.add(() async => 'ok');
    await expectLater(failing, throwsA(isA<StateError>()));
    expect(await after, 'ok');
    expect(queue.pending, 0);
  });

  test('order is kept even when earlier jobs are slower', () async {
    final order = <int>[];
    await Future.wait([
      queue.add(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        order.add(1);
      }),
      queue.add(() async => order.add(2)),
      queue.add(() async => order.add(3)),
    ]);
    expect(order, [1, 2, 3]);
  });

  test('pending counts waiting and running jobs', () async {
    final a = queue.add(() async => 1);
    final b = queue.add(() async => 2);
    expect(queue.pending, 2);
    await Future.wait([a, b]);
    expect(queue.pending, 0);
  });
}

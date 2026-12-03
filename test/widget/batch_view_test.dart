import 'dart:async';

import 'package:approved_hai/app/config/app_keys.dart';
import 'package:approved_hai/app/config/app_routes.dart';
import 'package:approved_hai/app/config/app_theme.dart';
import 'package:approved_hai/app/mvvm/model/check_record.dart';
import 'package:approved_hai/app/mvvm/model/duty_result.dart';
import 'package:approved_hai/app/mvvm/model/imei.dart';
import 'package:approved_hai/app/mvvm/model/result.dart';
import 'package:approved_hai/app/mvvm/view/batch/batch_view.dart';
import 'package:approved_hai/app/mvvm/view_model/shell/shell_view_model.dart';
import 'package:approved_hai/app/repository/apis/weboc_api.dart';
import 'package:approved_hai/app/repository/check_repository.dart';
import 'package:approved_hai/app/repository/localdb/app_database.dart';
import 'package:approved_hai/app/services/haptic_service.dart';
import 'package:approved_hai/app/services/prefs_service.dart';
import 'package:approved_hai/app/services/request_queue.dart';
import 'package:approved_hai/app/services/tilt_service.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/pump_app.dart';

String withCheck(String fourteen) {
  for (var d = 0; d <= 9; d++) {
    if (Imei.isValid('$fourteen$d')) return '$fourteen$d';
  }
  throw StateError('no check digit');
}

/// Tax for the first IMEI, no record for the second, found (no tax) for the rest.
class FakeWeboc implements WebocApi {
  FakeWeboc(this.taxed, this.missing);
  final String taxed;
  final String missing;
  final calls = <String>[];

  @override
  Future<Result<DutyResult>> lookup(String imei) async {
    calls.add(imei);
    if (imei == missing) return const Ok(DutyNotFound());
    return Ok(
      DutyFound(
        totalPkr: imei == taxed ? 12500 : 0,
        totalText: imei == taxed ? 'PKR 12500.0000/-' : 'PKR 0/-',
        device: const DeviceInfo(brand: 'Apple', marketingName: 'iPhone 15'),
      ),
    );
  }
}

void main() {
  final a = withCheck('35693803564380');
  final b = withCheck('35693803564381');
  final c = withCheck('35693803564382');

  late AppDatabase db;
  late ProviderContainer container;
  late FakeWeboc weboc;

  setUp(() async {
    HapticService.enabled = false;
    db = AppDatabase(NativeDatabase.memory());
    weboc = FakeWeboc(a, b);
    final prefs = await testPrefs();
    container = ProviderContainer(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        deviceTiltProvider.overrideWith((ref) => const Stream<Offset>.empty()),
        appDatabaseProvider.overrideWithValue(db),
        webocApiProvider.overrideWithValue(weboc),
        requestQueueProvider.overrideWithValue(RequestQueue(spacing: Duration.zero)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<void> pumpBatch(WidgetTester tester, int? id) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      navigatorKey: rootNavigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: AppRoutes.batch,
          builder: (_, s) => BatchView(batchId: int.tryParse(s.uri.queryParameters['id'] ?? '')),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          scaffoldMessengerKey: rootMessengerKey,
          theme: AppTheme.light(),
        ),
      ),
    );
    unawaited(router.push(id == null ? AppRoutes.batch : AppRoutes.batchOf(id)));
    await tester.pump();
  }

  Future<void> settle(WidgetTester tester, [int frames = 8]) async {
    for (var i = 0; i < frames; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 5)));
      await tester.pump(const Duration(milliseconds: 120));
    }
  }

  Future<void> unmount(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('three pending rows resolve with "Sab check karein" and set the History badge', (tester) async {
    final repo = container.read(checkRepositoryProvider);
    final id = await tester.runAsync(() async {
      final batch = await repo.createBatch('Dukaan');
      for (final i in [a, b, c]) {
        await repo.addPending(batch.id, i);
      }
      return batch.id;
    });

    await pumpBatch(tester, id);
    await settle(tester);

    expect(find.text('Dukaan'), findsOneWidget);
    expect(find.text('Pending'), findsNWidgets(3));
    expect(find.text(Imei.format(a)), findsOneWidget);
    expect(container.read(historyBadgeProvider), isFalse);

    await tester.tap(find.text('Sab check karein'));
    await settle(tester, 20);

    expect(weboc.calls, [a, b, c]);
    expect(find.text('Tax found'), findsOneWidget);
    expect(find.text('No record'), findsOneWidget);
    expect(find.text('No tax'), findsOneWidget);
    expect(find.text('Rs 12,500'), findsWidgets);
    expect(find.text('Pending'), findsNothing);
    expect(container.read(historyBadgeProvider), isTrue);

    final rows = await tester.runAsync(() => repo.watchBatch(id!).first);
    expect(rows!.map((r) => r.dutyStatus), [DutyStatus.found, DutyStatus.notFound, DutyStatus.found]);
    await unmount(tester);
  });

  testWidgets('a new batch is created on the first manual add', (tester) async {
    await pumpBatch(tester, null);
    await settle(tester);

    expect(find.text('Batch khaali hai'), findsOneWidget);
    expect(find.byKey(const ValueKey('batch-name')), findsOneWidget);

    await tester.tap(find.text('Khud likhein'));
    await settle(tester);
    final field = find.byKey(const ValueKey('batch-manual-field'));

    await tester.enterText(field, '123');
    await tester.tap(find.text('Add karein'));
    await settle(tester);
    expect(find.text('Pending'), findsNothing);

    for (final i in [a, b, c]) {
      await tester.enterText(field, i);
      await tester.tap(find.text('Add karein'));
      await settle(tester);
    }

    expect(find.text('Pending'), findsNWidgets(3));
    final batches = await tester.runAsync(() => container.read(checkRepositoryProvider).watchBatches().first);
    expect(batches, hasLength(1));
    expect(batches!.single.name, startsWith('Batch '));
    await unmount(tester);
  });

  testWidgets('delete asks first, then removes the batch', (tester) async {
    final repo = container.read(checkRepositoryProvider);
    final id = await tester.runAsync(() async {
      final batch = await repo.createBatch('Old');
      await repo.addPending(batch.id, a);
      return batch.id;
    });
    await pumpBatch(tester, id);
    await settle(tester);

    await tester.tap(find.byKey(const ValueKey('batch-delete')));
    await settle(tester);
    expect(find.text('Batch delete karein?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('batch-delete-confirm')));
    await settle(tester);

    final batches = await tester.runAsync(() => repo.watchBatches().first);
    expect(batches, isEmpty);
    expect(find.text('home'), findsOneWidget);
    await unmount(tester);
  });
}

import 'dart:async';

import 'package:drift/drift.dart' hide Batch;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../mvvm/model/check_record.dart';
import '../mvvm/model/duty_result.dart';
import '../mvvm/model/imei.dart';
import '../mvvm/model/pta_status.dart';
import '../mvvm/model/result.dart';
import '../services/request_queue.dart';
import 'apis/weboc_api.dart';
import 'localdb/app_database.dart';

/// Checks, history, notes and batches (spec §5.3, §5.9). Cache-first duty
/// lookups through one shared 3 s queue. Never throws to view models.
class CheckRepository {
  CheckRepository(this._db, this._weboc, this._queue, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  final AppDatabase _db;
  final WebocApi _weboc;
  final RequestQueue _queue;
  final DateTime Function() _now;

  static const cacheFor = Duration(hours: 24);
  static const noteMax = 200;

  // ---- duty -------------------------------------------------------------

  /// Duty for [imei]: from the 24 h cache, else WeBOC through the queue.
  /// When WeBOC fails but an older copy exists, returns it marked stale.
  Future<({Result<DutyResult> result, DateTime? cachedAt})> duty(String imei, {bool force = false}) async {
    final cached = await (_db.select(_db.dutyCache)..where((c) => c.imei.equals(imei))).getSingleOrNull();
    if (!force && cached != null && _now().difference(cached.fetchedAt) < cacheFor) {
      return (result: Ok(DutyResult.decode(cached.payloadJson)), cachedAt: cached.fetchedAt);
    }
    final fresh = await _queue.add(() => _weboc.lookup(imei));
    switch (fresh) {
      case Ok(:final value):
        await _db
            .into(_db.dutyCache)
            .insertOnConflictUpdate(
              DutyCacheCompanion.insert(imei: imei, payloadJson: value.encode(), fetchedAt: _now()),
            );
        return (result: fresh, cachedAt: null);
      case Err():
        if (cached != null) return (result: Ok(DutyResult.decode(cached.payloadJson)), cachedAt: cached.fetchedAt);
        return (result: fresh, cachedAt: null);
    }
  }

  /// When the cached duty for [imei] was fetched from WeBOC, if it is cached.
  Future<DateTime?> dutyFetchedAt(String imei) async =>
      (await (_db.select(_db.dutyCache)..where((c) => c.imei.equals(imei))).getSingleOrNull())?.fetchedAt;

  /// Full check: validates, looks up duty and saves a history record.
  /// Invalid IMEIs fail fast with no network call.
  Future<Result<CheckRecord>> check(String imei, {int? batchId}) async {
    final digits = Imei.clean(imei);
    if (!Imei.isValid(digits)) return const Err(Failure(FailureKind.unknown, detail: 'invalid imei'));
    final d = await duty(digits);
    return switch (d.result) {
      Ok(:final value) => Ok(await _save(digits, value, batchId: batchId, cachedAt: d.cachedAt)),
      Err(:final failure) => Err(failure),
    };
  }

  /// Looks the duty up again for an existing record (skips the cache).
  Future<Result<CheckRecord>> recheck(int id) async {
    final rec = await getRecord(id);
    if (rec == null) return const Err(Failure(FailureKind.unknown, detail: 'record gone'));
    final d = await duty(rec.imei, force: true);
    switch (d.result) {
      case Ok(:final value):
        await _writeDuty(id, value);
        final updated = (await getRecord(id))!;
        return Ok(d.cachedAt == null ? updated : updated.copyWith(fromCache: true, cachedAt: d.cachedAt));
      case Err(:final failure):
        return Err(failure);
    }
  }

  Future<CheckRecord> _save(String imei, DutyResult duty, {int? batchId, DateTime? cachedAt}) async {
    final now = _now();
    final id = await _db
        .into(_db.checks)
        .insert(
          ChecksCompanion.insert(
            imei: imei,
            batchId: Value(batchId),
            dutyStatus: DutyStatus.pending.name,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await _writeDuty(id, duty);
    final rec = (await getRecord(id))!;
    return cachedAt == null ? rec : rec.copyWith(fromCache: true, cachedAt: cachedAt);
  }

  Future<void> _writeDuty(int id, DutyResult duty) =>
      (_db.update(_db.checks)..where((c) => c.id.equals(id))).write(switch (duty) {
        DutyFound(:final totalPkr, :final totalText, :final device) => ChecksCompanion(
          dutyStatus: Value(DutyStatus.found.name),
          totalPkr: Value(totalPkr),
          totalText: Value(totalText),
          deviceJson: Value(device.encode()),
          updatedAt: Value(_now()),
        ),
        DutyNotFound() => ChecksCompanion(dutyStatus: Value(DutyStatus.notFound.name), updatedAt: Value(_now())),
      });

  // ---- batch ------------------------------------------------------------

  Future<Batch> createBatch(String name) async {
    final now = _now();
    final clean = name.trim().isEmpty ? 'Batch ${now.day}/${now.month}' : name.trim();
    final id = await _db.into(_db.batches).insert(BatchesCompanion.insert(name: clean, createdAt: now));
    return Batch(id: id, name: clean, createdAt: now);
  }

  /// Adds a scanned IMEI to a batch as a pending row (no network yet).
  /// Returns null when the IMEI is invalid or already in the batch.
  Future<CheckRecord?> addPending(int batchId, String imei) async {
    if (!Imei.isValid(imei)) return null;
    final exists = await (_db.select(
      _db.checks,
    )..where((c) => c.batchId.equals(batchId) & c.imei.equals(imei))).getSingleOrNull();
    if (exists != null) return null;
    final now = _now();
    final id = await _db
        .into(_db.checks)
        .insert(
          ChecksCompanion.insert(
            imei: imei,
            batchId: Value(batchId),
            dutyStatus: DutyStatus.pending.name,
            createdAt: now,
            updatedAt: now,
          ),
        );
    return getRecord(id);
  }

  /// Resolves one pending / failed row through the queue.
  Future<Result<CheckRecord>> resolve(int id) async {
    final rec = await getRecord(id);
    if (rec == null) return const Err(Failure(FailureKind.unknown, detail: 'record gone'));
    final d = await duty(rec.imei);
    switch (d.result) {
      case Ok(:final value):
        await _writeDuty(id, value);
        return Ok((await getRecord(id))!);
      case Err(:final failure):
        await (_db.update(_db.checks)..where((c) => c.id.equals(id))).write(
          ChecksCompanion(dutyStatus: Value(DutyStatus.failed.name), updatedAt: Value(_now())),
        );
        return Err(failure);
    }
  }

  Stream<List<Batch>> watchBatches() => (_db.select(_db.batches)..orderBy([(b) => OrderingTerm.desc(b.createdAt)]))
      .watch()
      .map((rows) => [for (final r in rows) Batch(id: r.id, name: r.name, createdAt: r.createdAt)]);

  Stream<List<CheckRecord>> watchBatch(int batchId) =>
      (_db.select(_db.checks)
            ..where((c) => c.batchId.equals(batchId))
            ..orderBy([(c) => OrderingTerm.asc(c.id)]))
          .watch()
          .map((rows) => rows.map(_toRecord).toList());

  Future<void> deleteBatch(int batchId) async {
    await (_db.delete(_db.checks)..where((c) => c.batchId.equals(batchId))).go();
    await (_db.delete(_db.batches)..where((b) => b.id.equals(batchId))).go();
  }

  // ---- PTA, notes, history ---------------------------------------------

  /// Saves what DIRBS said, verbatim. The status comes from the message and
  /// the result [icon] file name DIRBS showed next to it (`ok_512.png`).
  Future<CheckRecord?> setPta(int id, String message, {String? icon}) async {
    await (_db.update(_db.checks)..where((c) => c.id.equals(id))).write(
      ChecksCompanion(
        ptaStatus: Value(PtaStatus.fromMessage(message, icon: icon).name),
        ptaMessage: Value(message.trim()),
        ptaCheckedAt: Value(_now()),
        updatedAt: Value(_now()),
      ),
    );
    return getRecord(id);
  }

  Future<void> setNote(int id, String? note) {
    final t = note?.trim() ?? '';
    final clipped = t.length > noteMax ? t.substring(0, noteMax) : t;
    return (_db.update(_db.checks)..where((c) => c.id.equals(id))).write(
      ChecksCompanion(note: Value(clipped.isEmpty ? null : clipped), updatedAt: Value(_now())),
    );
  }

  Future<CheckRecord?> getRecord(int id) async {
    final row = await (_db.select(_db.checks)..where((c) => c.id.equals(id))).getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  Stream<CheckRecord?> watchRecord(int id) => (_db.select(
    _db.checks,
  )..where((c) => c.id.equals(id))).watchSingleOrNull().map((r) => r == null ? null : _toRecord(r));

  /// Newest first. [query] matches IMEI digits, device name or note.
  Stream<List<CheckRecord>> watchHistory() =>
      (_db.select(_db.checks)..orderBy([(c) => OrderingTerm.desc(c.createdAt), (c) => OrderingTerm.desc(c.id)]))
          .watch()
          .map((rows) => rows.map(_toRecord).toList());

  static bool matches(CheckRecord r, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final digits = Imei.clean(q);
    if (digits.length >= 3 && r.imei.contains(digits)) return true;
    return (r.deviceName?.toLowerCase().contains(q) ?? false) || (r.note?.toLowerCase().contains(q) ?? false);
  }

  /// Deletes and returns the record so the caller can offer Undo.
  Future<CheckRecord?> delete(int id) async {
    final rec = await getRecord(id);
    if (rec != null) await (_db.delete(_db.checks)..where((c) => c.id.equals(id))).go();
    return rec;
  }

  Future<void> restore(CheckRecord r) => _db
      .into(_db.checks)
      .insertOnConflictUpdate(
        ChecksCompanion.insert(
          id: Value(r.id),
          imei: r.imei,
          batchId: Value(r.batchId),
          dutyStatus: r.dutyStatus.name,
          totalPkr: Value(r.totalPkr),
          totalText: Value(r.totalText),
          deviceJson: Value(r.device?.encode()),
          ptaStatus: Value(r.ptaStatus?.name),
          ptaMessage: Value(r.ptaMessage),
          ptaCheckedAt: Value(r.ptaCheckedAt),
          note: Value(r.note),
          createdAt: r.createdAt,
          updatedAt: r.updatedAt,
        ),
      );

  Future<void> clearHistory() async {
    await _db.delete(_db.checks).go();
    await _db.delete(_db.batches).go();
  }

  CheckRecord _toRecord(CheckRow r) => CheckRecord(
    id: r.id,
    imei: r.imei,
    batchId: r.batchId,
    dutyStatus: DutyStatus.values.asNameMap()[r.dutyStatus] ?? DutyStatus.failed,
    totalPkr: r.totalPkr,
    totalText: r.totalText,
    device: DeviceInfo.decode(r.deviceJson),
    ptaStatus: r.ptaStatus == null ? null : PtaStatus.values.asNameMap()[r.ptaStatus],
    ptaMessage: r.ptaMessage,
    ptaCheckedAt: r.ptaCheckedAt,
    note: r.note,
    createdAt: r.createdAt,
    updatedAt: r.updatedAt,
  );
}

/// One queue for the whole app so batch and single checks share the 3 s gap.
final requestQueueProvider = Provider<RequestQueue>((ref) => RequestQueue());

final checkRepositoryProvider = Provider<CheckRepository>(
  (ref) =>
      CheckRepository(ref.watch(appDatabaseProvider), ref.watch(webocApiProvider), ref.watch(requestQueueProvider)),
);

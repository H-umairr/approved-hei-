import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

part 'app_database.g.dart';

/// Every IMEI check (spec §6). Enums stored by name.
@DataClassName('CheckRow')
class Checks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get imei => text().withLength(min: 15, max: 15)();
  IntColumn get batchId => integer().nullable().references(Batches, #id, onDelete: KeyAction.setNull)();
  TextColumn get dutyStatus => text()();
  RealColumn get totalPkr => real().nullable()();
  TextColumn get totalText => text().nullable()();
  TextColumn get deviceJson => text().nullable()();
  TextColumn get ptaStatus => text().nullable()();
  TextColumn get ptaMessage => text().nullable()();
  DateTimeColumn get ptaCheckedAt => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

@DataClassName('BatchRow')
class Batches extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime()();
}

/// WeBOC answers kept for 24 h.
@DataClassName('DutyCacheRow')
class DutyCache extends Table {
  TextColumn get imei => text()();
  TextColumn get payloadJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {imei};
}

/// News headlines kept for 30 min (and shown offline).
@DataClassName('NewsCacheRow')
class NewsCache extends Table {
  TextColumn get id => text()();
  TextColumn get feedId => text()();
  TextColumn get source => text()();
  TextColumn get title => text()();
  TextColumn get link => text()();
  TextColumn get imageUrl => text().nullable()();
  DateTimeColumn get publishedAt => dateTime()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Checks, Batches, DutyCache, NewsCache])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? driftDatabase(name: 'approved_hai'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration =>
      MigrationStrategy(beforeOpen: (details) async => customStatement('PRAGMA foreign_keys = ON'));
}

/// Overridden in `main()` (and in tests with an in-memory database).
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

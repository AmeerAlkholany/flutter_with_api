import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../../../domain/models/sync_status.dart';

part 'app_database.g.dart';

/// The drift table backing the offline category storage.
@DataClassName('CategoryRow')
class CategoryTableRows extends Table {
  /// Stable key on this device; temporary for records created offline.
  TextColumn get localId => text()();

  /// Server id, or null until the server has accepted the category.
  IntColumn get remoteId => integer().nullable()();

  /// Category name shown to the user.
  TextColumn get name => text()();

  /// Optional description shown to the user.
  TextColumn get description => text().nullable()();

  /// Sync state of the record, stored as the enum's index.
  IntColumn get status => intEnum<SyncStatus>()();

  /// Name the server last confirmed, used for rollbacks.
  TextColumn get syncedName => text().nullable()();

  /// Description the server last confirmed, used for rollbacks.
  TextColumn get syncedDescription => text().nullable()();

  @override
  Set<Column> get primaryKey => {localId};
}

/// The drift database holding the offline category storage.
@DriftDatabase(tables: [CategoryTableRows])
class AppDatabase extends _$AppDatabase {
  /// Opens the database on the given [executor], e.g. an in-memory one in
  /// tests.
  AppDatabase(super.executor);

  /// Opens the database on the platform's documents folder.
  AppDatabase.defaults() : super(driftDatabase(name: 'api_flutter'));

  @override
  int get schemaVersion => 1;
}

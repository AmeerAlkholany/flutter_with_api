import 'package:drift/drift.dart';

import '../../../domain/models/category_record.dart';
import '../category_local_source.dart';
import 'app_database.dart';

/// [CategoryLocalSource] backed by a Drift (SQLite) database.
class DriftCategoryLocalSource implements CategoryLocalSource {
  /// Creates a source that reads and writes [database].
  DriftCategoryLocalSource(this._database);

  final AppDatabase _database;

  @override
  Future<List<CategoryRecord>> getAll() async {
    final rows = await _database.select(_database.categoryRows).get();
    return rows.map(_toRecord).toList();
  }

  @override
  Future<CategoryRecord?> getById(String localId) async {
    final query = _database.select(_database.categoryRows)
      ..where((row) => row.localId.equals(localId));
    final row = await query.getSingleOrNull();
    return row == null ? null : _toRecord(row);
  }

  @override
  Future<void> upsert(CategoryRecord record) {
    return _database
        .into(_database.categoryRows)
        .insertOnConflictUpdate(_toRow(record));
  }

  @override
  Future<void> upsertAll(List<CategoryRecord> records) {
    return _database.batch((batch) {
      for (final record in records) {
        batch.insert<CategoryRows, CategoryRow>(
          _database.categoryRows,
          _toRow(record),
          onConflict: DoUpdate((_) => _toRow(record)),
        );
      }
    });
  }

  @override
  Future<void> delete(String localId) {
    return (_database.delete(_database.categoryRows)
          ..where((row) => row.localId.equals(localId)))
        .go();
  }

  @override
  Future<void> clearAll() {
    return _database.delete(_database.categoryRows).go();
  }

  @override
  Future<List<CategoryRecord>> getPending() async {
    final all = await getAll();
    return all.where((record) => record.status.isPending).toList();
  }

  CategoryRecord _toRecord(CategoryRow row) {
    return CategoryRecord(
      localId: row.localId,
      remoteId: row.remoteId,
      name: row.name,
      description: row.description,
      status: row.status,
      syncedName: row.syncedName,
      syncedDescription: row.syncedDescription,
    );
  }

  CategoryRowsCompanion _toRow(CategoryRecord record) {
    return CategoryRowsCompanion.insert(
      localId: record.localId,
      remoteId: Value(record.remoteId),
      name: record.name,
      description: Value(record.description),
      status: record.status,
      syncedName: Value(record.syncedName),
      syncedDescription: Value(record.syncedDescription),
    );
  }
}

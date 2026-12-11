import '../../domain/models/category_record.dart';

/// Device storage for categories. Implemented with Drift or Hive.
///
/// Both implementations must behave the same way. The shared contract tests
/// check this, so the storage engine can be switched without other changes.
abstract class CategoryLocalSource {
  /// Returns every stored record, including those pending deletion.
  Future<List<CategoryRecord>> getAll();

  /// Returns the record with [localId], or null when there is none.
  Future<CategoryRecord?> getById(String localId);

  /// Inserts the record, or replaces the one with the same local id.
  Future<void> upsert(CategoryRecord record);

  /// Inserts or replaces every record in [records].
  Future<void> upsertAll(List<CategoryRecord> records);

  /// Removes the record with [localId]. Does nothing when it is missing.
  Future<void> delete(String localId);

  /// Removes every record.
  Future<void> clearAll();

  /// Returns the records whose status is not [SyncStatus.synced].
  Future<List<CategoryRecord>> getPending() async {
    final all = await getAll();
    return all
        .where((CategoryRecord record) => record.status.isPending)
        .toList();
  }
}

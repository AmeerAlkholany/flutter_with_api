import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../../domain/models/category_record.dart';
import '../category_local_source.dart';
import 'category_record_adapter.dart';

/// [CategoryLocalSource] backed by a Hive box keyed by the record's local id.
class HiveCategoryLocalSource implements CategoryLocalSource {
  HiveCategoryLocalSource._(this._box);

  /// Name of the Hive box that stores the records.
  static const String boxName = 'categories';

  static bool _adapterRegistered = false;

  final Box<CategoryRecord> _box;

  /// Opens the box on the platform's documents folder and registers the
  /// record adapter.
  static Future<HiveCategoryLocalSource> open() async {
    await Hive.initFlutter();
    ensureAdapterRegistered();
    final box = await Hive.openBox<CategoryRecord>(boxName);
    return HiveCategoryLocalSource._(box);
  }

  /// Wraps an already opened [box]; used by tests.
  factory HiveCategoryLocalSource.fromBox(Box<CategoryRecord> box) {
    return HiveCategoryLocalSource._(box);
  }

  /// Registers [CategoryRecordAdapter] once per process.
  static void ensureAdapterRegistered() {
    if (_adapterRegistered) {
      return;
    }
    Hive.registerAdapter(CategoryRecordAdapter());
    _adapterRegistered = true;
  }

  @override
  Future<List<CategoryRecord>> getAll() async => _box.values.toList();

  @override
  Future<CategoryRecord?> getById(String localId) async => _box.get(localId);

  @override
  Future<void> upsert(CategoryRecord record) {
    return _box.put(record.localId, record);
  }

  @override
  Future<void> upsertAll(List<CategoryRecord> records) {
    return _box.putAll(<String, CategoryRecord>{
      for (final record in records) record.localId: record,
    });
  }

  @override
  Future<void> delete(String localId) => _box.delete(localId);

  @override
  Future<void> clearAll() => _box.clear();

  @override
  Future<List<CategoryRecord>> getPending() async {
    final all = await getAll();
    return all.where((record) => record.status.isPending).toList();
  }
}

import '../../core/errors/api_exception.dart';
import '../../core/utils/local_id_generator.dart';
import '../../domain/models/category_record.dart';
import '../../domain/models/sync_status.dart';
import '../local/category_local_source.dart';
import '../models/category_model.dart';
import 'category_repository.dart';

/// How a delete request should reach the server.
enum DeleteScope {
  /// Removes the record from this device only. A record the server already
  /// has may come back with the next pull, because the server still keeps it.
  localOnly,

  /// Marks the record pendingDelete so [CategoryOfflineRepository.sync]
  /// deletes it on the server. A record the server never accepted is removed
  /// locally right away, with no API call.
  permanent,
}

/// Outcome of one sync run.
class SyncResult {
  const SyncResult({
    required this.pushed,
    required this.merged,
    required this.removed,
    required this.errors,
  });

  /// Pending records the server accepted during the push phase.
  final int pushed;

  /// Server records merged into local storage during the pull phase.
  final int merged;

  /// Local synced records the server no longer has.
  final int removed;

  /// Human-readable problems found during the run, one per record.
  final List<String> errors;

  /// True when at least one record reported a problem.
  bool get hasErrors => errors.isNotEmpty;
}

/// Keeps the local storage as the source of truth and syncs it with the API.
///
/// Every create, update and delete is written to [CategoryLocalSource] first
/// and marked pending, so the UI updates instantly even offline. [sync] then
/// pushes the pending changes and pulls the server list, rolling back what
/// the server rejects with a 4xx response.
class CategoryOfflineRepository {
  /// Creates a repository over [localSource] and the [remote] API.
  CategoryOfflineRepository({
    required CategoryLocalSource localSource,
    required CategoryRepository remote,
  }) : _local = localSource,
       _remoteApi = remote;

  final CategoryLocalSource _local;
  final CategoryRepository _remoteApi;

  bool _isSyncing = false;

  /// Returns every record stored on this device.
  Future<List<CategoryRecord>> loadAll() => _local.getAll();

  /// Saves the new category locally and marks it pendingCreate.
  Future<CategoryRecord> createCategory({
    required String name,
    String? description,
  }) async {
    final record = CategoryRecord(
      localId: LocalIdGenerator.newId(),
      name: name,
      description: description,
      status: SyncStatus.pendingCreate,
    );
    await _local.upsert(record);
    return record;
  }

  /// Saves the edit locally and marks the record pendingUpdate.
  ///
  /// A pendingCreate record keeps its status, since the server has not
  /// accepted the category yet. Every other state becomes pendingUpdate:
  /// editing a synced record queues the change, and editing a pendingDelete
  /// record cancels the planned deletion and queues the change instead.
  Future<CategoryRecord> updateCategory(
    CategoryRecord record, {
    required String name,
    String? description,
  }) async {
    final status = record.status == SyncStatus.pendingCreate
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;
    final updated = record.copyWith(
      name: name,
      description: description,
      status: status,
    );
    await _local.upsert(updated);
    return updated;
  }

  /// Deletes the record according to [scope].
  ///
  /// A record the server never accepted ([CategoryRecord.remoteId] is null)
  /// is always removed locally only: there is nothing to delete on the
  /// server, so no API call is made.
  Future<void> deleteCategory(
    CategoryRecord record, {
    required DeleteScope scope,
  }) async {
    if (scope == DeleteScope.localOnly || record.remoteId == null) {
      await _local.delete(record.localId);
      return;
    }
    await _local.upsert(record.copyWith(status: SyncStatus.pendingDelete));
  }

  /// Syncs local storage with the server in two phases.
  ///
  /// Phase one pushes pending creates, then updates, then deletes, mapping
  /// temporary local ids to server ids. Phase two pulls the server list and
  /// merges it without touching records that are still pending, and removes
  /// local synced records the server no longer has. Returns null when a run
  /// is already in progress.
  Future<SyncResult?> sync() async {
    if (_isSyncing) {
      return null;
    }
    _isSyncing = true;
    try {
      final errors = <String>[];
      final gate = _PushGate(errors);
      final pushed = await _pushPending(gate);
      final pulled = await _pullAndMerge(errors);
      return SyncResult(
        pushed: pushed,
        merged: pulled.merged,
        removed: pulled.removed,
        errors: errors,
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Pushes the pending records to the server in the order create, update,
  /// delete. Reports any problem to [gate] and returns the pushed count.
  ///
  /// A 4xx response means the server refused this record on purpose, so the
  /// record is rolled back to its last synced state (or removed for a
  /// create) and the run continues. A 5xx response or a network error keeps
  /// the record pending and stops the push phase for the rest of the run.
  Future<int> _pushPending(_PushGate gate) async {
    final pending = await _local.getPending();
    final creates = _ofStatus(pending, SyncStatus.pendingCreate);
    final updates = _ofStatus(pending, SyncStatus.pendingUpdate);
    final deletes = _ofStatus(pending, SyncStatus.pendingDelete);
    var pushed = 0;

    for (final record in creates) {
      if (gate.stop) break;
      if (await _pushCreate(record, gate)) {
        pushed += 1;
      }
    }
    for (final record in updates) {
      if (gate.stop) break;
      if (await _pushUpdate(record, gate)) {
        pushed += 1;
      }
    }
    for (final record in deletes) {
      if (gate.stop) break;
      if (await _pushDelete(record, gate)) {
        pushed += 1;
      }
    }
    return pushed;
  }

  static List<CategoryRecord> _ofStatus(
    List<CategoryRecord> records,
    SyncStatus status,
  ) {
    return records.where((record) => record.status == status).toList();
  }

  Future<bool> _pushCreate(CategoryRecord record, _PushGate gate) async {
    try {
      final created = await _remoteApi.createCategory(
        name: record.name,
        description: record.description,
      );
      final remoteId = created?.id ?? await _findRemoteIdByName(record);
      if (remoteId == null) {
        gate.report('تعذّر ربط القسم "${record.name}" بمعرّف الخادم.');
        return false;
      }
      await _local.upsert(record.asSynced(remoteId: remoteId));
      return true;
    } on ApiException catch (error) {
      if (error.isClientError) {
        // The server refused the create, so the record never existed there:
        // drop it locally again.
        await _local.delete(record.localId);
        gate.report('رفض الخادم إنشاء "${record.name}": ${error.message}');
        return false;
      }
      return gate.keepPending(record, 'إنشاء', error);
    }
  }

  Future<bool> _pushUpdate(CategoryRecord record, _PushGate gate) async {
    final remoteId = record.remoteId;
    if (remoteId == null) {
      gate.report('القسم "${record.name}" بلا معرّف خادم، تم تخطّيه.');
      return false;
    }
    try {
      await _remoteApi.updateCategory(
        id: remoteId,
        name: record.name,
        description: record.description,
      );
      await _local.upsert(record.asSynced());
      return true;
    } on ApiException catch (error) {
      if (error.isClientError) {
        await _local.upsert(record.revertToSynced());
        gate.report('رفض الخادم تعديل "${record.name}": ${error.message}');
        return false;
      }
      return gate.keepPending(record, 'تعديل', error);
    }
  }

  Future<bool> _pushDelete(CategoryRecord record, _PushGate gate) async {
    final remoteId = record.remoteId;
    if (remoteId == null) {
      // The server never accepted this category; dropping it locally is the
      // whole delete.
      await _local.delete(record.localId);
      return true;
    }
    try {
      await _remoteApi.deleteCategory(remoteId);
      await _local.delete(record.localId);
      return true;
    } on ApiException catch (error) {
      if (error.isClientError) {
        // The server still has the record (or says the delete is invalid),
        // so put it back as synced; the next pull sorts out any mismatch.
        await _local.upsert(record.revertToSynced());
        gate.report('رفض الخادم حذف "${record.name}": ${error.message}');
        return false;
      }
      return gate.keepPending(record, 'حذف', error);
    }
  }

  /// Looks the created category up on the server by name, for servers that
  /// answer a create without a body. Returns the first id no local record
  /// already claims.
  Future<int?> _findRemoteIdByName(CategoryRecord created) async {
    final server = await _remoteApi.getCategories();
    final claimed = (await _local.getAll())
        .map((record) => record.remoteId)
        .whereType<int>()
        .toSet();
    for (final item in server) {
      if (item.name == created.name && !claimed.contains(item.id)) {
        return item.id;
      }
    }
    return null;
  }

  /// Pulls the server list and merges it into local storage.
  ///
  /// Records still pending are left untouched. New server records are added
  /// as synced, synced records are refreshed from the server, and local
  /// synced records the server no longer has are removed. Appends any
  /// problem to [errors].
  Future<_PullOutcome> _pullAndMerge(List<String> errors) async {
    final List<CategoryModel> server;
    try {
      server = await _remoteApi.getCategories();
    } on ApiException catch (error) {
      errors.add('تعذّر جلب الأقسام من الخادم: ${error.message}');
      return const _PullOutcome(merged: 0, removed: 0);
    }

    final locals = await _local.getAll();
    final byRemoteId = <int, CategoryRecord>{
      for (final record in locals)
        if (record.remoteId != null) record.remoteId!: record,
    };
    final serverIds = <int>{};
    final merged = <CategoryRecord>[];
    for (final item in server) {
      serverIds.add(item.id);
      final existing = byRemoteId[item.id];
      if (existing != null && existing.status != SyncStatus.synced) {
        // A pending local edit wins over the server copy.
        continue;
      }
      merged.add(
        CategoryRecord.fromServer(
          localId: existing?.localId ?? LocalIdGenerator.newId(),
          remoteId: item.id,
          name: item.name,
          description: item.description,
        ),
      );
    }
    final removedIds = <String>[
      for (final record in locals)
        if (record.status == SyncStatus.synced &&
            record.remoteId != null &&
            !serverIds.contains(record.remoteId))
          record.localId,
    ];

    if (merged.isNotEmpty) {
      await _local.upsertAll(merged);
    }
    for (final localId in removedIds) {
      await _local.delete(localId);
    }
    return _PullOutcome(merged: merged.length, removed: removedIds.length);
  }
}

/// Collects the messages of one push phase and stops it after a network or
/// server failure, since the following pushes would fail the same way.
class _PushGate {
  _PushGate(this.errors);

  final List<String> errors;

  /// True once a push failed for a reason that will not go away within this
  /// run, so the remaining pushes are skipped.
  bool stop = false;

  /// Appends a message for the UI.
  void report(String message) => errors.add(message);

  /// Reports that [record] stays pending and stops the phase.
  bool keepPending(CategoryRecord record, String action, ApiException error) {
    stop = true;
    report(
      'تعذّر إرسال $action "${record.name}"، ستُعاد المحاولة: '
      '${error.message}',
    );
    return false;
  }
}

/// How many records the pull phase merged and removed.
class _PullOutcome {
  const _PullOutcome({required this.merged, required this.removed});

  final int merged;
  final int removed;
}

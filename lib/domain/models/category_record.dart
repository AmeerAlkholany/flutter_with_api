import 'sync_status.dart';

/// A category stored on the device, together with its sync state.
///
/// [localId] is the device's own key and never changes. [remoteId] is set once
/// the server has accepted the category. [syncedName] and [syncedDescription]
/// hold the last state the server confirmed, so a rejected change can be rolled
/// back.
class CategoryRecord {
  const CategoryRecord({
    required this.localId,
    required this.name,
    required this.status,
    this.remoteId,
    this.description,
    this.syncedName,
    this.syncedDescription,
  });

  /// Creates a record that came from the server and is already in sync.
  factory CategoryRecord.fromServer({
    required String localId,
    required int remoteId,
    required String name,
    String? description,
  }) {
    return CategoryRecord(
      localId: localId,
      remoteId: remoteId,
      name: name,
      description: description,
      status: SyncStatus.synced,
      syncedName: name,
      syncedDescription: description,
    );
  }

  /// Stable key on this device. Temporary for records created offline.
  final String localId;

  /// Server id, or null until the server has accepted the category.
  final int? remoteId;

  /// Category name shown to the user.
  final String name;

  /// Optional description shown to the user.
  final String? description;

  /// Sync state of this record.
  final SyncStatus status;

  /// Name the server last confirmed. Used to roll back a rejected update.
  final String? syncedName;

  /// Description the server last confirmed.
  final String? syncedDescription;

  /// Returns a copy with the given local edits.
  ///
  /// Set [clearDescription] to remove the description.
  CategoryRecord copyWith({
    String? name,
    String? description,
    bool clearDescription = false,
    SyncStatus? status,
  }) {
    return CategoryRecord(
      localId: localId,
      remoteId: remoteId,
      name: name ?? this.name,
      description: clearDescription ? null : (description ?? this.description),
      status: status ?? this.status,
      syncedName: syncedName,
      syncedDescription: syncedDescription,
    );
  }

  /// Returns this record marked as matching the server.
  ///
  /// [remoteId] is kept when the server did not report one.
  CategoryRecord asSynced({int? remoteId}) {
    return CategoryRecord(
      localId: localId,
      remoteId: remoteId ?? this.remoteId,
      name: name,
      description: description,
      status: SyncStatus.synced,
      syncedName: name,
      syncedDescription: description,
    );
  }

  /// Returns this record reset to the last state the server confirmed.
  CategoryRecord revertToSynced() {
    return CategoryRecord(
      localId: localId,
      remoteId: remoteId,
      name: syncedName ?? name,
      description: syncedDescription,
      status: SyncStatus.synced,
      syncedName: syncedName ?? name,
      syncedDescription: syncedDescription,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is CategoryRecord &&
        other.localId == localId &&
        other.remoteId == remoteId &&
        other.name == name &&
        other.description == description &&
        other.status == status &&
        other.syncedName == syncedName &&
        other.syncedDescription == syncedDescription;
  }

  @override
  int get hashCode => Object.hash(
    localId,
    remoteId,
    name,
    description,
    status,
    syncedName,
    syncedDescription,
  );

  @override
  String toString() => 'CategoryRecord($localId, $name, $status)';
}

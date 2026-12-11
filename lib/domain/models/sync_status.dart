/// Where a category stands relative to the server.
enum SyncStatus {
  /// Matches the last state the server confirmed.
  synced,

  /// Created on this device and not yet accepted by the server.
  pendingCreate,

  /// Edited on this device and waiting to be sent to the server.
  pendingUpdate,

  /// Deleted on this device and waiting to be deleted on the server.
  pendingDelete;

  /// True when the change still has to reach the server.
  bool get isPending => this != SyncStatus.synced;
}

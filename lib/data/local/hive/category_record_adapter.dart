import 'package:hive_ce_flutter/hive_flutter.dart';

import '../../../domain/models/category_record.dart';
import '../../../domain/models/sync_status.dart';

/// Hive [TypeAdapter] for [CategoryRecord], hand-written so the Hive engine
/// needs no build_runner step of its own.
class CategoryRecordAdapter extends TypeAdapter<CategoryRecord> {
  @override
  final int typeId = 23;

  @override
  CategoryRecord read(BinaryReader reader) {
    final localId = reader.readString();
    final hasRemoteId = reader.readBool();
    final remoteId = hasRemoteId ? reader.readInt() : null;
    final name = reader.readString();
    final hasDescription = reader.readBool();
    final description = hasDescription ? reader.readString() : null;
    final status = SyncStatus.values[reader.readByte()];
    final hasSyncedName = reader.readBool();
    final syncedName = hasSyncedName ? reader.readString() : null;
    final hasSyncedDescription = reader.readBool();
    final syncedDescription = hasSyncedDescription
        ? reader.readString()
        : null;

    return CategoryRecord(
      localId: localId,
      remoteId: remoteId,
      name: name,
      description: description,
      status: status,
      syncedName: syncedName,
      syncedDescription: syncedDescription,
    );
  }

  @override
  void write(BinaryWriter writer, CategoryRecord obj) {
    writer
      ..writeString(obj.localId)
      ..writeBool(obj.remoteId != null);
    if (obj.remoteId != null) {
      writer.writeInt(obj.remoteId!);
    }
    writer
      ..writeString(obj.name)
      ..writeBool(obj.description != null);
    if (obj.description != null) {
      writer.writeString(obj.description!);
    }
    writer.writeByte(obj.status.index);
    writer.writeBool(obj.syncedName != null);
    if (obj.syncedName != null) {
      writer.writeString(obj.syncedName!);
    }
    writer.writeBool(obj.syncedDescription != null);
    if (obj.syncedDescription != null) {
      writer.writeString(obj.syncedDescription!);
    }
  }
}

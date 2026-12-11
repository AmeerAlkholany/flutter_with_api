import 'dart:io';

import 'package:api_flutter/data/local/category_local_source.dart';
import 'package:api_flutter/data/local/drift/app_database.dart';
import 'package:api_flutter/data/local/drift/drift_category_local_source.dart';
import 'package:api_flutter/data/local/hive/category_record_adapter.dart';
import 'package:api_flutter/data/local/hive/hive_category_local_source.dart';
import 'package:api_flutter/domain/models/category_record.dart';
import 'package:api_flutter/domain/models/sync_status.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

void main() {
  Hive.registerAdapter(CategoryRecordAdapter());

  group('DriftCategoryLocalSource', () {
    late AppDatabase database;

    setUp(() {
      database = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() => database.close());

    runSharedBehaviorTests(() => DriftCategoryLocalSource(database));
  });

  group('HiveCategoryLocalSource', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('hive_categories_test');
      Hive.init(tempDir.path);
      await Hive.openBox<CategoryRecord>(HiveCategoryLocalSource.boxName);
    });

    tearDown(() async {
      await Hive.deleteBoxFromDisk(HiveCategoryLocalSource.boxName);
      await tempDir.delete(recursive: true);
    });

    runSharedBehaviorTests(
      () => HiveCategoryLocalSource.fromBox(
        Hive.box<CategoryRecord>(HiveCategoryLocalSource.boxName),
      ),
    );
  });
}

/// The same behavior contract for both storage engines.
void runSharedBehaviorTests(CategoryLocalSource Function() makeSource) {
  CategoryRecord syncedRecord(String localId, {String name = 'قسم'}) {
    return CategoryRecord(
      localId: localId,
      remoteId: int.tryParse(localId.replaceAll(RegExp(r'\D'), '')),
      name: name,
      status: SyncStatus.synced,
      syncedName: name,
    );
  }

  test('round-trips every field of a record', () async {
    final source = makeSource();
    const record = CategoryRecord(
      localId: 'local-1',
      remoteId: 7,
      name: 'إلكترونيات',
      description: 'أجهزة',
      status: SyncStatus.pendingUpdate,
      syncedName: 'الاسم القديم',
      syncedDescription: 'الوصف القديم',
    );

    await source.upsert(record);

    expect(await source.getById('local-1'), record);
  });

  test('round-trips every sync status', () async {
    final source = makeSource();
    for (final status in SyncStatus.values) {
      final record = CategoryRecord(
        localId: 'local-$status',
        name: 'قسم $status',
        status: status,
      );
      await source.upsert(record);
      expect(await source.getById('local-$status'), record);
    }
  });

  test('getAll returns every stored record', () async {
    final source = makeSource();
    await source.upsertAll(<CategoryRecord>[
      syncedRecord('local-1'),
      syncedRecord('local-2', name: 'قسم آخر'),
    ]);

    final all = await source.getAll();

    expect(all, hasLength(2));
    expect(
      all.map((record) => record.localId),
      containsAll(<String>['local-1', 'local-2']),
    );
  });

  test('upserting the same local id replaces the record', () async {
    final source = makeSource();
    await source.upsert(syncedRecord('local-1', name: 'قبل'));
    await source.upsert(syncedRecord('local-1', name: 'بعد'));

    final all = await source.getAll();

    expect(all, hasLength(1));
    expect(all.single.name, 'بعد');
  });

  test('upsertAll inserts new records and replaces existing ones', () async {
    final source = makeSource();
    await source.upsert(syncedRecord('local-1', name: 'قبل'));
    await source.upsertAll(<CategoryRecord>[
      syncedRecord('local-1', name: 'بعد'),
      syncedRecord('local-2'),
    ]);

    final all = await source.getAll();

    expect(all, hasLength(2));
    expect(
      all.singleWhere((record) => record.localId == 'local-1').name,
      'بعد',
    );
  });

  test('delete removes only the target record', () async {
    final source = makeSource();
    await source.upsertAll(<CategoryRecord>[
      syncedRecord('local-1'),
      syncedRecord('local-2'),
    ]);

    await source.delete('local-1');

    expect(await source.getById('local-1'), isNull);
    expect(await source.getById('local-2'), isNotNull);
  });

  test('deleting a missing id does nothing', () async {
    final source = makeSource();
    await source.upsert(syncedRecord('local-1'));

    await source.delete('local-404');

    expect(await source.getAll(), hasLength(1));
  });

  test('clearAll empties the storage', () async {
    final source = makeSource();
    await source.upsertAll(<CategoryRecord>[
      syncedRecord('local-1'),
      syncedRecord('local-2'),
    ]);

    await source.clearAll();

    expect(await source.getAll(), isEmpty);
  });

  test('getPending returns only the non-synced records', () async {
    final source = makeSource();
    await source.upsertAll(<CategoryRecord>[
      syncedRecord('local-1'),
      const CategoryRecord(
        localId: 'local-2',
        name: 'قسم جديد',
        status: SyncStatus.pendingCreate,
      ),
      const CategoryRecord(
        localId: 'local-3',
        name: 'قسم محذوف',
        status: SyncStatus.pendingDelete,
      ),
    ]);

    final pending = await source.getPending();

    expect(
      pending.map((record) => record.localId),
      <String>{'local-2', 'local-3'},
    );
  });
}

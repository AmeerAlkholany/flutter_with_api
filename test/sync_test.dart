import 'dart:async';

import 'package:api_flutter/core/errors/api_exception.dart';
import 'package:api_flutter/data/local/drift/app_database.dart';
import 'package:api_flutter/data/local/drift/drift_category_local_source.dart';
import 'package:api_flutter/data/models/category_model.dart';
import 'package:api_flutter/data/repositories/category_offline_repository.dart';
import 'package:api_flutter/data/repositories/category_repository.dart';
import 'package:api_flutter/domain/models/category_record.dart';
import 'package:api_flutter/domain/models/sync_status.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemoteRepository extends Mock implements CategoryRepository {}

void main() {
  late AppDatabase database;
  late DriftCategoryLocalSource local;
  late _MockRemoteRepository remote;
  late CategoryOfflineRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    local = DriftCategoryLocalSource(database);
    remote = _MockRemoteRepository();
    repository = CategoryOfflineRepository(localSource: local, remote: remote);
  });

  tearDown(() => database.close());

  void stubGetCategories(List<CategoryModel> server) {
    when(() => remote.getCategories()).thenAnswer((_) async => server);
  }

  test('create saves locally first without any API call', () async {
    final record = await repository.createCategory(name: 'قسم جديد');

    expect(record.status, SyncStatus.pendingCreate);
    expect(record.remoteId, isNull);
    expect(await local.getById(record.localId), record);
    verifyNever(
      () => remote.createCategory(name: 'قسم جديد', description: null),
    );
  });

  test(
    'edit marks a synced record pendingUpdate keeping the synced state',
    () async {
      final record = CategoryRecord.fromServer(
        localId: 'local-1',
        remoteId: 5,
        name: 'الأصل',
        description: 'الوصف',
      );
      await local.upsert(record);

      final edited = await repository.updateCategory(
        record,
        name: 'المعدّل',
        description: 'وصف جديد',
      );

      expect(edited.status, SyncStatus.pendingUpdate);
      final stored = await local.getById('local-1');
      expect(stored!.name, 'المعدّل');
      expect(stored.syncedName, 'الأصل');
    },
  );

  test('editing a pendingCreate record keeps it pendingCreate', () async {
    final record = await repository.createCategory(name: 'أ');

    final edited = await repository.updateCategory(record, name: 'أ2');

    expect(edited.status, SyncStatus.pendingCreate);
  });

  test('editing a pendingDelete record turns it pendingUpdate', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 5,
      name: 'الأصل',
    );
    await local.upsert(record);
    await repository.deleteCategory(record, scope: DeleteScope.permanent);
    final pendingDelete = (await local.getById('local-1'))!;

    final edited = await repository.updateCategory(pendingDelete, name: 'ب2');

    expect(edited.status, SyncStatus.pendingUpdate);
  });

  test(
    'deleting a never-synced record removes it locally with no API call',
    () async {
      final record = await repository.createCategory(name: 'معلّق');

      await repository.deleteCategory(record, scope: DeleteScope.permanent);

      expect(await local.getById(record.localId), isNull);
      verifyNever(() => remote.deleteCategory(any()));
    },
  );

  test('deleting a synced record marks it pendingDelete', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 5,
      name: 'الأصل',
    );
    await local.upsert(record);

    await repository.deleteCategory(record, scope: DeleteScope.permanent);

    final stored = await local.getById('local-1');
    expect(stored!.status, SyncStatus.pendingDelete);
    verifyNever(() => remote.deleteCategory(5));
  });

  test('local-only delete removes even a synced record', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 5,
      name: 'الأصل',
    );
    await local.upsert(record);

    await repository.deleteCategory(record, scope: DeleteScope.localOnly);

    expect(await local.getById('local-1'), isNull);
  });

  test(
    'sync pushes a create and maps the temporary id to the server id',
    () async {
      final record = await repository.createCategory(
        name: 'قسم جديد',
        description: 'وصف',
      );
      when(
        () => remote.createCategory(name: 'قسم جديد', description: 'وصف'),
      ).thenAnswer((_) async => const CategoryModel(id: 11, name: 'قسم جديد'));
      stubGetCategories(const <CategoryModel>[
        CategoryModel(id: 11, name: 'قسم جديد'),
      ]);

      final result = await repository.sync();

      expect(result!.pushed, 1);
      final stored = await local.getById(record.localId);
      expect(stored!.status, SyncStatus.synced);
      expect(stored.remoteId, 11);
      expect(stored.syncedName, 'قسم جديد');
    },
  );

  test('a bodyless create response falls back to a name lookup', () async {
    final record = await repository.createCategory(name: 'قسم جديد');
    when(() => remote.createCategory(name: 'قسم جديد', description: null))
        .thenAnswer((_) async => null);
    stubGetCategories(const <CategoryModel>[
      CategoryModel(id: 3, name: 'قسم جديد'),
    ]);

    final result = await repository.sync();

    expect(result!.pushed, 1);
    final stored = await local.getById(record.localId);
    expect(stored!.remoteId, 3);
    expect(stored.status, SyncStatus.synced);
  });

  test('sync pulls new server records as synced', () async {
    stubGetCategories(const <CategoryModel>[
      CategoryModel(id: 1, name: 'من الخادم'),
    ]);

    final result = await repository.sync();

    expect(result!.merged, 1);
    final all = await local.getAll();
    expect(all.single.name, 'من الخادم');
    expect(all.single.status, SyncStatus.synced);
  });

  test(
    'pull keeps pending records and removes synced ones missing on the server',
    () async {
      final pending = CategoryRecord.fromServer(
        localId: 'local-2',
        remoteId: 2,
        name: 'من الخادم القديم',
      ).copyWith(name: 'معلّق', status: SyncStatus.pendingUpdate);
      await local.upsertAll(<CategoryRecord>[
        CategoryRecord.fromServer(
          localId: 'local-1',
          remoteId: 1,
          name: 'سيُحذف',
        ),
        pending,
      ]);
      stubGetCategories(const <CategoryModel>[
        CategoryModel(id: 2, name: 'من الخادم القديم'),
        CategoryModel(id: 3, name: 'جديد'),
      ]);
      // يدفع السجل المعلّق أولاً كأي مزامنة، لذا نجعل الدفع يفشل بخطأ شبكة
      // ليبقى السجل معلّقاً حتى مرحلة الجلب.
      when(() => remote.updateCategory(id: 2, name: 'معلّق', description: null))
          .thenThrow(const ApiException('تعذّر الاتصال'));

      final result = await repository.sync();

      expect(result!.removed, 1);
      final all = await local.getAll();
      final kept = all.singleWhere((record) => record.remoteId == 2);
      expect(kept.name, 'معلّق');
      expect(kept.status, SyncStatus.pendingUpdate);
      expect(all.where((record) => record.name == 'سيُحذف'), isEmpty);
      expect(all.singleWhere((record) => record.remoteId == 3).name, 'جديد');
    },
  );

  test('rolls back a rejected update on 4xx and reports it', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 5,
      name: 'الأصل',
    );
    await local.upsert(record);
    await repository.updateCategory(record, name: 'المعدّل');
    when(() => remote.updateCategory(id: 5, name: 'المعدّل', description: null))
        .thenThrow(const ApiException('بيانات غير صالحة', statusCode: 422));
    stubGetCategories(const <CategoryModel>[
      CategoryModel(id: 5, name: 'الأصل'),
    ]);

    final result = await repository.sync();

    expect(result!.errors, isNotEmpty);
    final stored = await local.getById('local-1');
    expect(stored!.status, SyncStatus.synced);
    expect(stored.name, 'الأصل');
  });

  test('rolls back a rejected create on 4xx by removing it', () async {
    await repository.createCategory(name: 'قسم جديد');
    when(() => remote.createCategory(name: 'قسم جديد', description: null))
        .thenThrow(const ApiException('اسم مكرر', statusCode: 400));
    stubGetCategories(const <CategoryModel>[]);

    final result = await repository.sync();

    expect(result!.errors, isNotEmpty);
    expect(await local.getAll(), isEmpty);
  });

  test(
    'a network failure keeps records pending and stops the push phase',
    () async {
      await repository.createCategory(name: 'أول');
      await repository.createCategory(name: 'ثاني');
      when(() => remote.createCategory(name: 'أول', description: null))
          .thenThrow(const ApiException('تعذّر الاتصال'));
      stubGetCategories(const <CategoryModel>[]);

      final result = await repository.sync();

      expect(result!.errors, isNotEmpty);
      final all = await local.getAll();
      expect(all, hasLength(2));
      expect(
        all.every((record) => record.status == SyncStatus.pendingCreate),
        isTrue,
      );
      verifyNever(() => remote.createCategory(name: 'ثاني', description: null));
    },
  );

  test('a rejected delete on 4xx puts the record back as synced', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 5,
      name: 'الأصل',
    );
    await local.upsert(record);
    await repository.deleteCategory(record, scope: DeleteScope.permanent);
    when(() => remote.deleteCategory(5))
        .thenThrow(const ApiException('غير مسموح', statusCode: 403));
    stubGetCategories(const <CategoryModel>[
      CategoryModel(id: 5, name: 'الأصل'),
    ]);

    final result = await repository.sync();

    expect(result!.errors, isNotEmpty);
    final stored = await local.getById('local-1');
    expect(stored!.status, SyncStatus.synced);
  });

  test('a successful delete push removes the record locally', () async {
    final record = CategoryRecord.fromServer(
      localId: 'local-1',
      remoteId: 9,
      name: 'الأصل',
    );
    await local.upsert(record);
    await repository.deleteCategory(record, scope: DeleteScope.permanent);
    when(() => remote.deleteCategory(9)).thenAnswer((_) async {});
    stubGetCategories(const <CategoryModel>[]);

    final result = await repository.sync();

    expect(result!.pushed, 1);
    expect(await local.getById('local-1'), isNull);
  });

  test('sync is guarded against concurrent runs', () async {
    final gate = Completer<CategoryModel?>();
    when(() => remote.createCategory(name: 'قسم جديد', description: null))
        .thenAnswer((_) => gate.future);
    stubGetCategories(const <CategoryModel>[]);
    await repository.createCategory(name: 'قسم جديد');

    final first = repository.sync();
    final second = await repository.sync();

    expect(second, isNull);
    gate.complete(const CategoryModel(id: 1, name: 'قسم جديد'));
    final result = await first;
    expect(result!.pushed, 1);
  });

  test(
    'a pull failure is reported and leaves local storage untouched',
    () async {
      await local.upsert(
        CategoryRecord.fromServer(
          localId: 'local-1',
          remoteId: 1,
          name: 'محلي',
        ),
      );
      when(() => remote.getCategories())
          .thenThrow(const ApiException('تعذّر الاتصال'));

      final result = await repository.sync();

      expect(result!.errors, isNotEmpty);
      expect(await local.getAll(), hasLength(1));
    },
  );
}

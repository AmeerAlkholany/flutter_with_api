import 'package:api_flutter/data/repositories/category_offline_repository.dart';
import 'package:api_flutter/domain/models/category_record.dart';
import 'package:api_flutter/domain/models/sync_status.dart';
import 'package:api_flutter/presentation/widgets/category_delete_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const syncedRecord = CategoryRecord(
    localId: 'local-1',
    remoteId: 5,
    name: 'إلكترونيات',
    status: SyncStatus.synced,
    syncedName: 'إلكترونيات',
  );

  const neverSyncedRecord = CategoryRecord(
    localId: 'local-2',
    name: 'معلّق',
    status: SyncStatus.pendingCreate,
  );

  /// Opens the dialog and returns a reader for the scope it eventually
  /// reports, since the dialog writes it when a button is tapped.
  Future<DeleteScope? Function()> openDialog(
    WidgetTester tester,
    CategoryRecord record,
  ) async {
    DeleteScope? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (BuildContext context) => Center(
            child: TextButton(
              onPressed: () async {
                result = await showDialog<DeleteScope>(
                  context: context,
                  builder: (BuildContext context) =>
                      CategoryDeleteDialog(record: record),
                );
              },
              child: const Text('افتح'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    return () => result;
  }

  testWidgets('offers both scopes with an explanation for a synced record', (
    tester,
  ) async {
    await openDialog(tester, syncedRecord);

    expect(find.text('حذف من الهاتف فقط'), findsOneWidget);
    expect(find.text('حذف نهائي'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
    expect(find.textContaining('قد يظهر مجدداً'), findsOneWidget);
  });

  testWidgets('returns localOnly for remove-from-phone', (tester) async {
    final readResult = await openDialog(tester, syncedRecord);

    await tester.tap(find.text('حذف من الهاتف فقط'));
    await tester.pumpAndSettle();

    expect(readResult(), DeleteScope.localOnly);
  });

  testWidgets('returns permanent for delete-permanently', (tester) async {
    final readResult = await openDialog(tester, syncedRecord);

    await tester.tap(find.text('حذف نهائي'));
    await tester.pumpAndSettle();

    expect(readResult(), DeleteScope.permanent);
  });

  testWidgets('returns null when cancelled', (tester) async {
    final readResult = await openDialog(tester, syncedRecord);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    expect(readResult(), isNull);
  });

  testWidgets('shows a single delete for a record the server never accepted', (
    tester,
  ) async {
    final readResult = await openDialog(tester, neverSyncedRecord);

    expect(find.text('حذف من الهاتف فقط'), findsNothing);
    expect(find.text('حذف'), findsOneWidget);

    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(readResult(), DeleteScope.permanent);
  });
}

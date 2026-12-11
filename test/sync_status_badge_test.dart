import 'package:api_flutter/domain/models/sync_status.dart';
import 'package:api_flutter/presentation/widgets/sync_status_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpBadge(WidgetTester tester, SyncStatus status) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Center(child: SyncStatusBadge(status: status)),
          ),
        ),
      ),
    );
  }

  testWidgets('labels a synced record', (tester) async {
    await pumpBadge(tester, SyncStatus.synced);

    expect(find.text('مُزامَن'), findsOneWidget);
  });

  testWidgets('labels a pending create', (tester) async {
    await pumpBadge(tester, SyncStatus.pendingCreate);

    expect(find.text('جديد معلّق'), findsOneWidget);
  });

  testWidgets('labels a pending update', (tester) async {
    await pumpBadge(tester, SyncStatus.pendingUpdate);

    expect(find.text('تعديل معلّق'), findsOneWidget);
  });

  testWidgets('labels a pending delete', (tester) async {
    await pumpBadge(tester, SyncStatus.pendingDelete);

    expect(find.text('حذف معلّق'), findsOneWidget);
  });
}

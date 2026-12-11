import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/repositories/category_offline_repository.dart';
import '../../domain/models/category_record.dart';
import '../controllers/auth_controller.dart';
import '../controllers/category_controller.dart';
import '../widgets/category_delete_dialog.dart';
import '../widgets/category_form_dialog.dart';
import '../widgets/sync_stats_bar.dart';
import '../widgets/sync_status_badge.dart';

class CategoriesPage extends StatelessWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<CategoryController>();
    final email = Get.find<AuthController>().userEmail;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text('الأقسام'),
            if (email.isNotEmpty)
              Text(
                email,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: <Widget>[
          // المزامنة تجلب تغييرات الخادم وتدفع المعلّق منها.
          IconButton(
            onPressed: controller.sync,
            icon: const Icon(Icons.sync),
            tooltip: 'مزامنة',
          ),
          Obx(() {
            if (!controller.isSyncing.value) {
              return const SizedBox.shrink();
            }
            return const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            );
          }),
          IconButton(
            onPressed: _confirmLogout,
            icon: const Icon(Icons.logout),
            tooltip: 'تسجيل الخروج',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: controller.sync,
        child: Obx(() {
          final isLoading = controller.isLoading.value;
          final error = controller.errorMessage.value;
          final items = controller.categories;

          if (isLoading && items.isEmpty) {
            return const _ScrollableCenter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: CircularProgressIndicator(),
              ),
            );
          }

          if (error != null && items.isEmpty) {
            return _ScrollableCenter(
              child: _ErrorState(message: error, onRetry: controller.sync),
            );
          }

          if (items.isEmpty) {
            return _ScrollableCenter(child: _EmptyState(onAdd: _openCreate));
          }

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SyncStatsBar(
                  total: controller.total,
                  syncedCount: controller.syncedCount,
                  pendingCount: controller.pendingCount,
                  isSyncing: controller.isSyncing.value,
                  onSync: controller.sync,
                ),
              ),
              Expanded(
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (BuildContext context, int index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (BuildContext context, int index) {
                    final record = items[index];
                    return _CategoryTile(
                      record: record,
                      onEdit: () => _openEdit(record),
                      onDelete: () => _confirmDelete(record),
                    );
                  },
                ),
              ),
            ],
          );
        }),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        icon: const Icon(Icons.add),
        label: const Text('قسم جديد'),
      ),
    );
  }

  Future<void> _openCreate() async {
    await _openForm(null);
  }

  Future<void> _openEdit(CategoryRecord record) async {
    await _openForm(record);
  }

  Future<void> _openForm(CategoryRecord? record) async {
    final controller = Get.find<CategoryController>();
    final result = await Get.dialog<CategoryFormResult>(
      CategoryFormDialog(category: record),
    );

    if (result == null) {
      return;
    }

    final success = record == null
        ? await controller.addCategory(
            name: result.name,
            description: result.description,
          )
        : await controller.editCategory(
            record: record,
            name: result.name,
            description: result.description,
          );

    if (!success) {
      return;
    }

    Get.snackbar(
      record == null ? 'تمت الإضافة' : 'تم التعديل',
      'حُفظ القسم "${result.name}" على الجهاز، وسيُزامن مع الخادم تلقائياً.',
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _confirmDelete(CategoryRecord record) async {
    final choice = await Get.dialog<DeleteScope>(
      CategoryDeleteDialog(record: record),
    );

    if (choice == null) {
      return;
    }

    final success = await Get.find<CategoryController>().removeCategory(
      record,
      scope: choice,
    );

    if (success) {
      final message = switch (choice) {
        DeleteScope.localOnly =>
          'حُذف "${record.name}" من الجهاز فقط؛ إن كان مُزامَناً فقد يظهر '
              'مجدداً بعد المزامنة القادمة.',
        DeleteScope.permanent =>
          record.remoteId == null
              ? 'حُذف "${record.name}" من الجهاز.'
              : 'سُيحذف "${record.name}" من الخادم عند المزامنة القادمة.',
      };
      Get.snackbar(
        'تم الحذف',
        message,
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 3),
      );
    }
  }

  Future<void> _confirmLogout() async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد إنهاء الجلسة الحالية؟'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Get.back<bool>(result: false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Get.back<bool>(result: true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      return;
    }

    await Get.find<AuthController>().logout();
  }
}

/// يوسّط المحتوى داخل مساحة قابلة للتمرير حتى يعمل السحب للتحديث
/// في حالات التحميل والخطأ والفراغ.
class _ScrollableCenter extends StatelessWidget {
  const _ScrollableCenter({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.record,
    required this.onEdit,
    required this.onDelete,
  });

  final CategoryRecord record;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final hasRemoteId = record.remoteId != null;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: colors.primaryContainer,
          child: Text(
            hasRemoteId ? '#${record.remoteId}' : 'محلي',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
        title: Text(
          record.name,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: record.description == null
            ? null
            : Text(
                record.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SyncStatusBadge(status: record.status),
            const SizedBox(width: 4),
            IconButton(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'تعديل',
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline),
              tooltip: 'حذف',
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.category_outlined, size: 64, color: colors.outline),
          const SizedBox(height: 16),
          Text('لا توجد أقسام بعد', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            'أضف أول قسم للبدء بإدارة القائمة.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('إضافة قسم'),
          ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(Icons.cloud_off_outlined, size: 64, color: colors.error),
          const SizedBox(height: 16),
          Text('تعذّر تحميل الأقسام', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => onRetry(),
            icon: const Icon(Icons.refresh),
            label: const Text('إعادة المحاولة'),
          ),
        ],
      ),
    );
  }
}

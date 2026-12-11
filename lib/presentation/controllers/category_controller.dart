import 'package:get/get.dart';

import '../../core/errors/api_exception.dart';
import '../../core/network/network_service.dart';
import '../../data/repositories/category_offline_repository.dart';
import '../../domain/models/category_record.dart';
import '../../domain/models/sync_status.dart';

/// يدير قائمة الأقسام المخزّنة على الجهاز وحالة مزامنتها مع الخادم.
///
/// كل عمليات الإضافة والتعديل والحذف تُحفظ محلياً أولاً ثم تُوسم بالحالة
/// المعلّقة، وتُرسل إلى الخادم عبر [sync] تلقائياً عند عودة الاتصال أو يدوياً.
class CategoryController extends GetxController {
  CategoryController(this._repository, this._network);

  final CategoryOfflineRepository _repository;
  final NetworkService _network;

  /// الأقسام المخزّنة على الجهاز، مرتّبة بالاسم.
  final RxList<CategoryRecord> categories = <CategoryRecord>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxnString errorMessage = RxnString();

  Worker? _autoSyncWorker;

  /// إجمالي الأقسام المخزّنة على الجهاز.
  int get total => categories.length;

  /// عدد الأقسام المُزامنة مع الخادم.
  int get syncedCount => _countWhere((record) => !record.status.isPending);

  /// عدد الأقسام المعلّقة التي لم يقرّها الخادم بعد.
  int get pendingCount => _countWhere((record) => record.status.isPending);

  int _countWhere(bool Function(CategoryRecord) test) =>
      categories.where(test).length;

  @override
  void onInit() {
    super.onInit();
    // مزامنة تلقائية عند عودة الاتصال، مع تحرير المستمع عند إغلاق المتحكم.
    _autoSyncWorker = ever<bool>(_network.isOnline, (online) {
      if (online) {
        sync();
      }
    });
    loadLocal();
    if (_network.isOnline.value) {
      sync();
    }
  }

  @override
  void onClose() {
    _autoSyncWorker?.dispose();
    super.onClose();
  }

  /// يقرأ التخزين المحلي فقط دون الاتصال بالخادم.
  Future<void> loadLocal() async {
    isLoading.value = true;
    try {
      await _reload();
      errorMessage.value = null;
    } on Exception catch (error) {
      errorMessage.value = 'تعذّر قراءة التخزين المحلي: $error';
    } finally {
      isLoading.value = false;
    }
  }

  /// يشغّل المزامنة ذوي الطورين ثم يعيد قراءة التخزين المحلي.
  Future<void> sync() async {
    if (isSyncing.value) {
      return;
    }
    isSyncing.value = true;
    try {
      final result = await _repository.sync();
      await _reload();
      if (result != null && result.hasErrors) {
        errorMessage.value = result.errors.first;
        _showSnackbar('نتائج المزامنة', result.errors.join('\n'));
      } else {
        errorMessage.value = null;
      }
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      _showSnackbar('تعذّرت المزامنة', error.message);
    } finally {
      isSyncing.value = false;
    }
  }

  /// يحفظ قسماً جديداً على الجهاز ويوسمه pendingCreate.
  Future<bool> addCategory({
    required String name,
    String? description,
  }) {
    return _mutate(
      () => _repository.createCategory(name: name, description: description),
    );
  }

  /// يحفظ التعديل على الجهاز ويوسم السجل pendingUpdate.
  Future<bool> editCategory({
    required CategoryRecord record,
    required String name,
    String? description,
  }) {
    return _mutate(
      () => _repository.updateCategory(
        record,
        name: name,
        description: description,
      ),
    );
  }

  /// يحذف السجل حسب [scope] ثم يعيد قراءة القائمة.
  Future<bool> removeCategory(
    CategoryRecord record, {
    required DeleteScope scope,
  }) {
    return _mutate(() => _repository.deleteCategory(record, scope: scope));
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    try {
      await action();
      await _reload();
      errorMessage.value = null;
      // عند وجود اتصال نزامن فوراً حتى يعود الشعار أخضر بسرعة، وعند
      // الانقطاع تبقى العملية معلّقة حتى عودة الاتصال.
      if (_network.isOnline.value) {
        sync();
      }
      return true;
    } on Exception catch (error) {
      _showSnackbar('تعذّر إتمام العملية', error.toString());
      return false;
    }
  }

  Future<void> _reload() async {
    categories.assignAll(await _repository.loadAll());
    _sortCategories();
  }

  void _sortCategories() {
    final sorted = [...categories]..sort((a, b) => a.name.compareTo(b.name));
    categories.assignAll(sorted);
  }

  void _showSnackbar(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 4),
    );
  }
}

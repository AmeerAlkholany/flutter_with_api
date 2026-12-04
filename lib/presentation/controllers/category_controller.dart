import 'package:get/get.dart';

import '../../core/errors/api_exception.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';

/// يدير حالة قائمة الأقسام وعمليات الإضافة والتعديل والحذف.
class CategoryController extends GetxController {
  CategoryController(this._repository);

  final CategoryRepository _repository;

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxnString errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchCategories();
  }

  Future<void> fetchCategories({bool showLoader = true}) async {
    if (showLoader) {
      isLoading.value = true;
    }
    errorMessage.value = null;
    try {
      final result = await _repository.getCategories();
      categories.assignAll(result);
    } on ApiException catch (error) {
      errorMessage.value = error.message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addCategory({required String name, String? description}) {
    return _mutate(
      () => _repository.createCategory(name: name, description: description),
    );
  }

  Future<bool> editCategory({
    required int id,
    required String name,
    String? description,
  }) {
    return _mutate(
      () => _repository.updateCategory(
        id: id,
        name: name,
        description: description,
      ),
    );
  }

  Future<bool> removeCategory(int id) async {
    isSubmitting.value = true;
    try {
      await _repository.deleteCategory(id);
      categories.removeWhere((CategoryModel item) => item.id == id);
      return true;
    } on ApiException catch (error) {
      _showError('تعذّر الحذف', error.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> _mutate(Future<void> Function() action) async {
    isSubmitting.value = true;
    try {
      await action();
      await fetchCategories(showLoader: false);
      return true;
    } on ApiException catch (error) {
      _showError('تعذّر إتمام العملية', error.message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  void _showError(String title, String message) {
    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      duration: const Duration(seconds: 4),
    );
  }
}

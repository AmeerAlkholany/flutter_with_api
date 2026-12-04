import 'package:get/get.dart';

import '../../data/repositories/category_repository.dart';
import '../controllers/category_controller.dart';

class CategoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoryController>(
      () => CategoryController(Get.find<CategoryRepository>()),
      fenix: true,
    );
  }
}

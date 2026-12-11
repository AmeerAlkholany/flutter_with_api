import 'package:get/get.dart';

import '../../core/network/network_service.dart';
import '../../data/repositories/category_offline_repository.dart';
import '../controllers/category_controller.dart';

class CategoryBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<CategoryController>(
      () => CategoryController(
        Get.find<CategoryOfflineRepository>(),
        Get.find<NetworkService>(),
      ),
      fenix: true,
    );
  }
}

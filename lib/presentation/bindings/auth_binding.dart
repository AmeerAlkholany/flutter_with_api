import 'package:get/get.dart';

import '../../core/storage/token_storage_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../controllers/auth_controller.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<AuthController>(
      () => AuthController(
        Get.find<AuthRepository>(),
        Get.find<TokenStorageService>(),
      ),
      fenix: true,
    );
  }
}

import 'package:get/get.dart';

import '../../core/errors/api_exception.dart';
import '../../core/storage/token_storage_service.dart';
import '../../data/repositories/auth_repository.dart';
import '../../routes/app_routes.dart';

/// يدير حالة المصادقة (تسجيل الدخول، التسجيل، تسجيل الخروج).
class AuthController extends GetxController {
  AuthController(this._repository, this._tokenStorage);

  final AuthRepository _repository;
  final TokenStorageService _tokenStorage;

  final RxBool isLoading = false.obs;
  final RxnString errorMessage = RxnString();

  String get userEmail => _tokenStorage.userEmail ?? '';

  Future<bool> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      final result = await _repository.login(email: email, password: password);
      _tokenStorage.saveAuthData(
        accessToken: result.accessToken,
        email: result.email.isEmpty ? email : result.email,
        refreshToken: result.refreshToken,
        fullName: result.fullName,
        expiration: result.expiration,
      );
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;
    try {
      await _repository.register(
        fullName: fullName,
        email: email,
        password: password,
      );
      return true;
    } on ApiException catch (error) {
      errorMessage.value = error.message;
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearAll();
    Get.offAllNamed(Routes.login);
  }
}

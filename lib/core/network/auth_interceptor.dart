import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import '../constants/api_constants.dart';
import '../storage/token_storage_service.dart';

/// يحقن توكن الوصول في كل طلب، ويعالج انتهاء الصلاحية (401)
/// بمسح البيانات والتوجيه إلى صفحة تسجيل الدخول.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({required TokenStorageService tokenStorage})
      : _tokenStorage = tokenStorage;

  final TokenStorageService _tokenStorage;

  /// يمنع تكرار المعالجة عند وصول عدة استجابات 401 في وقت واحد.
  bool _isHandlingUnauthorized = false;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _tokenStorage.accessToken;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    try {
      final isUnauthorized = err.response?.statusCode == 401;
      if (isUnauthorized && !_isAuthEndpoint(err.requestOptions.path)) {
        await _handleUnauthorized();
      }
    } finally {
      handler.next(err);
    }
  }

  /// طلبات تسجيل الدخول والتسجيل تُعيد 401 عند بيانات خاطئة،
  /// ولا يجب أن تتسبب بمسح الجلسة الحالية.
  bool _isAuthEndpoint(String path) {
    return path.contains(ApiConstants.login) ||
        path.contains(ApiConstants.register);
  }

  Future<void> _handleUnauthorized() async {
    if (_isHandlingUnauthorized) {
      return;
    }
    _isHandlingUnauthorized = true;
    try {
      await _tokenStorage.clearAll();
      final currentRoute = Get.currentRoute;
      final canNavigate =
          Get.key.currentState != null &&
          currentRoute != Routes.login &&
          currentRoute != Routes.register;
      if (canNavigate) {
        Get.offAllNamed(Routes.login);
      }
    } finally {
      _isHandlingUnauthorized = false;
    }
  }
}

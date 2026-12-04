import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/storage/token_storage_service.dart';
import '../../routes/app_routes.dart';

/// يحمي المسارات التي تتطلب تسجيل الدخول، ويوفّر الدخول التلقائي
/// عندما يكون التوكن محفوظاً في التخزين.
class AuthGuardMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    final tokenStorage = Get.find<TokenStorageService>();
    if (tokenStorage.isLoggedIn) {
      return null;
    }
    return const RouteSettings(name: Routes.login);
  }
}

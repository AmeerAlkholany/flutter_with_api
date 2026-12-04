import 'package:get/get.dart';

import '../presentation/bindings/auth_binding.dart';
import '../presentation/bindings/category_binding.dart';
import '../presentation/middleware/auth_guard_middleware.dart';
import '../presentation/pages/categories_page.dart';
import '../presentation/pages/login_page.dart';
import '../presentation/pages/register_page.dart';
import 'app_routes.dart';

abstract final class AppPages {
  /// البدء بالأقسام يجعل AuthGuardMiddleware يوجّه إلى تسجيل الدخول
  /// عند غياب التوكن، ويحقّق الدخول التلقائي عند وجوده.
  static const String initial = Routes.categories;

  static final List<GetPage<dynamic>> pages = <GetPage<dynamic>>[
    GetPage<dynamic>(
      name: Routes.login,
      page: () => const LoginPage(),
      binding: AuthBinding(),
    ),
    GetPage<dynamic>(
      name: Routes.register,
      page: () => const RegisterPage(),
      binding: AuthBinding(),
    ),
    GetPage<dynamic>(
      name: Routes.categories,
      page: () => const CategoriesPage(),
      bindings: <Bindings>[AuthBinding(), CategoryBinding()],
      middlewares: <GetMiddleware>[AuthGuardMiddleware()],
    ),
  ];
}

import 'package:get/get.dart';

import '../presentation/bindings/auth_binding.dart';
import '../presentation/pages/login_page.dart';
import '../presentation/pages/register_page.dart';
import 'app_routes.dart';

abstract final class AppPages {
  static const String initial = Routes.login;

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
  ];
}

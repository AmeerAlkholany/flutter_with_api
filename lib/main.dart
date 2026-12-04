import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:material_ui/material_ui.dart';

import 'core/network/dio_client.dart';
import 'core/storage/token_storage_service.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/category_repository.dart';
import 'routes/app_pages.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة GetStorage قبل استخدام TokenStorageService.
  await GetStorage.init();

  final tokenStorage = Get.put<TokenStorageService>(TokenStorageService());
  final dioClient = Get.put<DioClient>(DioClient(tokenStorage: tokenStorage));
  Get.put<AuthRepository>(AuthRepository(dioClient));
  Get.put<CategoryRepository>(CategoryRepository(dioClient));

  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'إدارة الأقسام',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E)),
      ),
      initialRoute: AppPages.initial,
      getPages: AppPages.pages,
      builder: (BuildContext context, Widget? child) {
        // واجهة التطبيق عربية بالكامل.
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}

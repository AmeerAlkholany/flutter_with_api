import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'core/network/dio_client.dart';
import 'core/network/network_service.dart';
import 'core/storage/token_storage_service.dart';
import 'data/local/category_local_source.dart';
import 'data/local/drift/app_database.dart';
import 'data/local/drift/drift_category_local_source.dart';
import 'data/local/hive/hive_category_local_source.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/category_offline_repository.dart';
import 'data/repositories/category_repository.dart';
import 'presentation/widgets/connection_banner.dart';
import 'routes/app_pages.dart';

/// التبديل بين محرّكي التخزين المحلي: تغيير هذا الثابت وحده كافٍ،
/// فيختار true محرّك Hive وfalse محرّك Drift (SQLite).
const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // تهيئة GetStorage قبل استخدام TokenStorageService مع مسار بديل عند تعذّر مجلد المستندات.
  final storageBox = await _initStorage();

  final tokenStorage = Get.put<TokenStorageService>(
    TokenStorageService(box: storageBox),
  );
  final dioClient = Get.put<DioClient>(DioClient(tokenStorage: tokenStorage));
  Get.put<AuthRepository>(AuthRepository(dioClient));
  Get.put<CategoryRepository>(CategoryRepository(dioClient));
  Get.put<CategoryLocalSource>(await _createLocalSource());
  Get.put<CategoryOfflineRepository>(
    CategoryOfflineRepository(
      localSource: Get.find<CategoryLocalSource>(),
      remote: Get.find<CategoryRepository>(),
    ),
  );
  Get.put<NetworkService>(NetworkService(), permanent: true);

  runApp(const App());
}

/// Chooses the storage engine from [useHiveStorage] alone.
Future<CategoryLocalSource> _createLocalSource() async {
  if (useHiveStorage) {
    return HiveCategoryLocalSource.open();
  }
  return DriftCategoryLocalSource(AppDatabase.defaults());
}

/// تهيئة GetStorage مع مسار بديل عند تعذّر مجلد المستندات.
Future<GetStorage> _initStorage() async {
  try {
    await GetStorage.init();
    return GetStorage();
  } catch (error) {
    debugPrint('GetStorage.init failed, falling back to temp dir: $error');
    const fallbackContainer = 'api_flutter_fallback';
    final fallbackBox = GetStorage(
      fallbackContainer,
      Directory.systemTemp.path,
    );
    try {
      await fallbackBox.initStorage;
    } catch (fallbackError) {
      debugPrint('Fallback GetStorage.init failed: $fallbackError');
    }
    return fallbackBox;
  }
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
        // واجهة التطبيق عربية بالكامل، وشريط الاتصال يظهر فوق كل الشاشات.
        return Directionality(
          textDirection: TextDirection.rtl,
          child: GlobalConnectionBanner(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
    );
  }
}

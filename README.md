# api_flutter

تطبيق Flutter متصل بـ API حيّة، مبني بمعمارية نظيفة (Clean Architecture)
وباستخدام **Dio** (مع Interceptors) و **GetStorage** و **GetX**.

## الميزات

- **المصادقة:** تسجيل حساب جديد `/api/auth/register`، تسجيل الدخول
  `/api/auth/login`، وحفظ التوكن وبيانات المستخدم في GetStorage.
- **التوجيه المحمي:** `AuthGuardMiddleware` يحمي صفحة الأقسام، ويحقّق الدخول
  التلقائي (Auto-Login) عند وجود توكن صالح، وإلا يوجّه إلى `/login`.
- **CRUD كامل للأقسام:** عرض القائمة (GET)، إضافة قسم (POST)، تعديل (PUT)،
  وحذف (DELETE) عبر `/api/Categories`.
- **واجهة تفاعلية بـ Obx:** تغطي حالات التحميل والخطأ والفراغ والبيانات،
  مع Pull-to-Refresh يعمل في جميع الحالات.
- **معالجة أخطاء مركزية:** `ApiErrorHandler` يفكّك `DioException` وصيغة
  ProblemDetails القياسية في ASP.NET Core (`title`, `detail`, `errors`)
  والصيغة المخصصة (`message`, `errors`) إلى رسائل عربية واضحة.

## هيكل المشروع

```
lib/
├── core/
│   ├── constants/api_constants.dart        عناوين الـ API والمهلات
│   ├── errors/api_exception.dart           استثناء يحمل رسالة جاهزة للعرض
│   ├── network/
│   │   ├── dio_client.dart                 إعدادات Dio والـ Interceptors
│   │   ├── auth_interceptor.dart           حقن التوكن ومعالجة 401
│   │   └── api_error_handler.dart          تحويل الأخطاء إلى رسائل
│   └── storage/token_storage_service.dart  GetStorage: التوكن وبيانات المستخدم
├── data/
│   ├── models/                             AuthResponseModel, CategoryModel
│   └── repositories/                       AuthRepository, CategoryRepository
├── presentation/
│   ├── controllers/                        AuthController, CategoryController
│   ├── bindings/                           AuthBinding, CategoryBinding
│   ├── middleware/auth_guard_middleware.dart
│   ├── pages/                              login, register, categories
│   └── widgets/                            AuthScaffold, CategoryFormDialog
├── routes/                                 app_routes.dart, app_pages.dart
└── main.dart                               تهيئة GetStorage و Dio والخدمات
```

## التشغيل

```bash
flutter pub get
flutter run
```

لتغيير عنوان الخادم عدّل `baseUrl` في
`lib/core/constants/api_constants.dart`.

## التشغيل على Windows

المتطلبات: Flutter SDK، و**Visual Studio 2022** مع حزمة
*Desktop development with C++* (بدونها يفشل بناء سطح المكتب).

```powershell
flutter config --enable-windows-desktop
flutter pub get
flutter run -d windows
```

لبناء نسخة نهائية تُنقل كملف تنفيذي:

```powershell
flutter build windows --release
```

تجد الناتج في `build\windows\x64\runner\Release\`، ويكفي نسخ المجلد كاملاً
إلى الجهاز المستهدف.

ملاحظات خاصة بـ Windows:

- لا يحتاج Windows أي إعداد لاتصالات **HTTP**، خلافاً لـ Android و iOS.
- السحب للتحديث (Pull-to-Refresh) لا يعمل بالفأرة، لذلك أُضيف زر تحديث في
  شريط عنوان صفحة الأقسام.
- يُحفظ التخزين المحلي (GetStorage) في مجلد المستندات للمستخدم الحالي.
- بناء Windows يعمل تلقائياً في CI عبر وظيفة `Build Windows`.

## التحقق

```bash
flutter analyze     # يجب أن ينتهي بدون أخطاء
flutter test        # اختبارات ApiErrorHandler والنماذج
```

نفس الأمرين يعملان تلقائياً عبر GitHub Actions
(`.github/workflows/flutter.yml`) عند كل دفعة إلى `main`.

## ملاحظات

- عنوان الخادم يستخدم **HTTP**، لذلك تم تمكين `usesCleartextTraffic` في
  `AndroidManifest.xml` وإضافة `NSAllowsArbitraryLoads` في `Info.plist`.
  عند الانتقال إلى HTTPS يُفضّل إزالة الإعدادين.
- واجهة التطبيق عربية بالكامل، والاتجاه RTL مضبوط من `main.dart`.
- تستخدم الواجهات `package:flutter/material.dart` لأن `GetMaterialApp` في
  GetX 4 مبنية على مكتبة Material القديمة. الحزمة مهجورة في Flutter 3.47+
  (مع إيقاف `deprecated_member_use` في `analysis_options.yaml`)، وسيُعاد
  الترحيل إلى `material_ui` عند الانتقال إلى GetX 5.
- الصفحات مسؤولة عن الواجهة فقط، وكل نداءات الشبكة تمر عبر طبقة
  `repositories` ثم `controllers`.

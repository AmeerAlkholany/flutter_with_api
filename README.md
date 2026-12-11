# api_flutter

تطبيق Flutter متصل بـ API حيّة، مبني بمعمارية نظيفة (Clean Architecture) وبنمط
**Offline-First**، باستخدام **Dio** (مع Interceptors) و **GetStorage** و **GetX**
وتخزين محلي مزدوج (Drift أو Hive).

## الميزات

- **المصادقة:** تسجيل حساب جديد `/api/auth/register`، تسجيل الدخول
  `/api/auth/login`، وحفظ التوكن وبيانات المستخدم في GetStorage.
- **التوجيه المحمي:** `AuthGuardMiddleware` يحمي صفحة الأقسام، ويحقّق الدخول
  التلقائي (Auto-Login) عند وجود توكن صالح، وإلا يوجّه إلى `/login`.
- **Offline-First للأقسام:** كل عملية إضافة أو تعديل أو حذف تُحفظ محلياً أولاً
  وتُوسم بحالة مزامنة (`SyncStatus`)، فتتحدّث الواجهة فوراً حتى بدون إنترنت، ثم
  تُزامن مع `/api/Categories` تلقائياً عند عودة الاتصال أو يدوياً من زر المزامنة.
- **محرّكا تخزين محلي:** Drift (SQLite) أو Hive (NoSQL) خلف واجهة واحدة
  `CategoryLocalSource`، والتبديل بينهما سطر واحد (`useHiveStorage` في
  `main.dart`) عبر Dependency Injection.
- **مراقبة الشبكة:** `NetworkService` يجمع بين `connectivity_plus` وطلب
  HTTP HEAD حقيقي لعنوان الخادم (لأن حالة الشبكة وحدها لا تثبت وجود إنترنت)، مع
  فحص دوري، وشريط اتصال عام يظهر فوق كل الشاشات (أحمر أثناء الانقطاع وأخضر
  لثوانٍ بعد العودة).
- **مزامنة ذو طورين:** دفع المعلّق (إنشاء ثم تعديل ثم حذف) مع ربط المعرفات
  المؤقتة بمعرفات الخادم، ثم جلب قائمة الخادم ودمجها دون الكتابة فوق السجلات
  المعلّقة وحذف السجلات المُزامنة التي لم يعد الخادم يملكها، مع قفل يمنع تشغيل
  مزامنتين معاً.
- **تراجع عند 4xx:** إذا رفض الخادم الدفع برموز 4xx يُعاد السجل إلى آخر حالة
  مُزامنة (أو يُحذف محلياً إن كان إنشاءً جديداً) مع رسالة واضحة، أما 5xx وأخطاء
  الشبكة فيبقى السجل معلّقاً لإعادة المحاولة.
- **واجهة تفاعلية بـ Obx:** شريط إحصاءات (الإجمالي/المُزامَن/المعلّق) وزر مزامنة
  يدوي، وشعارات حالة لكل قسم، ونافذة حذف مزدوجة، والسحب للتحديث يعمل في جميع
  الحالات.
- **معالجة أخطاء مركزية:** `ApiErrorHandler` يفكّك `DioException` وصيغة
  ProblemDetails القياسية في ASP.NET Core إلى رسائل عربية واضحة.

## خريطة شعارات الحالة

| الحالة            | اللون  | المعنى                                    |
| ----------------- | ------ | ----------------------------------------- |
| `synced`          | أخضر   | مطابق لآخر حالة قرأها الخادم              |
| `pendingCreate`   | أصفر   | أُنشئ على الجهاز ولم يقبه الخادم بعد       |
| `pendingUpdate`   | أصفر   | عُدّل على الجهاز وينتظر الإرسال            |
| `pendingDelete`   | أزرق   | سيُحذف من الخادم عند المزامنة القادمة     |

## هيكل المشروع

```
lib/
├── core/
│   ├── constants/api_constants.dart        عناوين الـ API والمهلات
│   ├── errors/api_exception.dart           استثناء يحمل رسالة جاهزة للعرض
│   ├── network/
│   │   ├── dio_client.dart                 إعدادات Dio والـ Interceptors
│   │   ├── auth_interceptor.dart           حقن التوكن ومعالجة 401
│   │   ├── api_error_handler.dart          تحويل الأخطاء إلى رسائل
│   │   └── network_service.dart            اتصال + فحص HTTP HEAD حقيقي
│   ├── storage/token_storage_service.dart  GetStorage: التوكن وبيانات المستخدم
│   └── utils/local_id_generator.dart       معرفات محلية مؤقتة
├── data/
│   ├── local/
│   │   ├── category_local_source.dart      واجهة التخزين المحلي
│   │   ├── drift/                          AppDatabase + DriftCategoryLocalSource
│   │   └── hive/                           HiveCategoryLocalSource + TypeAdapter
│   ├── models/                             AuthResponseModel, CategoryModel
│   └── repositories/
│       ├── auth_repository.dart            المصادقة
│       ├── category_repository.dart        نداءات API الأقسام (remote)
│       └── category_offline_repository.dart الحفظ المحلي أولاً + المزامنة
├── domain/
│   └── models/                             CategoryRecord, SyncStatus
├── presentation/
│   ├── controllers/                        AuthController, CategoryController
│   ├── bindings/                           AuthBinding, CategoryBinding
│   ├── middleware/auth_guard_middleware.dart
│   ├── pages/                              login, register, categories
│   └── widgets/                            AuthScaffold, CategoryFormDialog,
│                                           ConnectionBanner, SyncStatsBar,
│                                           SyncStatusBadge, CategoryDeleteDialog
├── routes/                                 app_routes.dart, app_pages.dart
└── main.dart                               التهيئة وحقن الاعتماديات ومفتاح المحرّك
```

## التبديل بين محرّكي التخزين

في `lib/main.dart`:

```dart
const bool useHiveStorage = false; // true لمحرّك Hive، false لمحرّك Drift
```

هذا السطر وحده كافٍ: يختار الـ DI المحرّك المناسب ويمرّره إلى
`CategoryOfflineRepository`، ولا يحتاج أي ملف آخر أي تغيير.

## المزامنة: كيف تعمل

1. **الإضافة/التعديل/الحذف:** تُكتب محلياً فوراً بحالة معلّقة (الواجهة تتجاوب
   فوراً)، وعند وجود اتصال تُدفع مباشرة.
2. **عند عودة الاتصال:** `CategoryController` يستمع إلى `NetworkService.isOnline`
   عبر `ever` ويشغّل المزامنة تلقائياً (مع تحرير المستمع في `onClose`).
3. **طور الدفع:** يُرسل المعلّق بالترتيب: إنشاء ← تعديل ← حذف، ويُربط المعرف
   المحلي المؤقت بمعرف الخادم بعد الإنشاء (من جسم الاستجابة، أو بالبحث بالاسم
   عند جوب خالٍ). رفض 4xx يتراجع عن السجل ويكمل الباقي؛ 5xx/انقطاع يوقف الدفع
   ويُبقي السجلات معلّقة.
4. **طور الجلب:** يُدمج قائمة الخادم دون المساس بالمعلّق، ويُحذف محلياً كل سجل
   مُزامن لم يعد موجوداً على الخادم.
5. **الحذف المزدوج:** «حذف من الهاتف فقط» يزيل النسخة المحلية (وقد يظهر القسم
   مجدداً بعد المزامنة إن كان على الخادم)، و«حذف نهائي» يوسمه pendingDelete
   ليُحذف من الخادم. القسم الذي لم يصل الخادم بعد يُحذف محلياً مباشرة دون أي
   نداء شبكة.

## التشغيل

```bash
flutter pub get
dart run build_runner build   # يولّد كود Drift (app_database.g.dart)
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
- السحب للتحديث (Pull-to-Refresh) لا يعمل بالفأرة، لذلك أُضيف زر مزامنة في
  شريط عنوان صفحة الأقسام.
- يُحفظ التخزين المحلي (GetStorage و Drift/Hive) في مجلد المستندات للمستخدم
  الحالي.
- بناء Windows يعمل تلقائياً في CI عبر وظيفة `Build Windows`.

## التحقق

```bash
flutter analyze     # يجب أن ينتهي بدون أخطاء
flutter test        # اختبارات المصادر المحلية والمزامنة والشبكة والواجهات
```

نفس الأوامر (مع توليد كود Drift وفحص التنسيق) تعمل تلقائياً عبر GitHub Actions
(`.github/workflows/flutter.yml`) عند كل دفعة إلى `main` أو `feature/**`.

## ملاحظات

- عنوان الخادم يستخدم **HTTP**، لذلك تم تمكين `usesCleartextTraffic` في
  `AndroidManifest.xml` وإضافة `NSAllowsArbitraryLoads` في `Info.plist`.
  عند الانتقال إلى HTTPS يُفضّل إزالة الإعدادين.
- واجهة التطبيق عربية بالكامل، والاتجاه RTL مضبوط من `main.dart`.
- الصفحات مسؤولة عن الواجهة فقط، وكل منطق المزامنة يعيش في طبقة
  `repositories` ثم `controllers`.
- يفترض مصدر الدفع أن الخادم يعيد قسماً واحداً بعد POST (أو قائمة تُبحث فيها
  بالاسم)؛ ولا تُدمج تعارضات النص نفسه بين سجلين مختلفين (انظر قيود المزامنة
  في تقرير المشروع).


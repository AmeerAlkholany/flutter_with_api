/// ثوابت الاتصال بالـ API المستخدم في التطبيق.
class ApiConstants {
  const ApiConstants._();

  /// عنوان الخادم. استبدله بعنوان الـ API الخاص بك عند الحاجة،
  /// مثل: 'http://flutter-api-link.runasp.net'.
  static const String baseUrl = 'http://flutter-api-link.runasp.net';

  static const String register = '/api/Auth/register';
  static const String login = '/api/Auth/login';
  static const String categories = '/api/Categories';

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 20);
}

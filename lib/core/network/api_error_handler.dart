import 'package:dio/dio.dart';

/// يحوّل أخطاء [DioException] والاستجابات الفاشلة إلى رسائل عربية مفهومة.
///
/// يدعم صيغة ProblemDetails القياسية في ASP.NET Core
/// (`title`, `detail`, `errors`) وكذلك الصيغة المخصصة التي يعيدها الخادم
/// (`message`, `errors`) مثل 400 و401 و409.
class ApiErrorHandler {
  const ApiErrorHandler._();

  static String handle(Object error) {
    if (error is DioException) {
      return _fromDioException(error);
    }
    return 'حدث خطأ غير متوقع، حاول مرة أخرى.';
  }

  static String _fromDioException(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return 'انتهت مهلة الاتصال بالخادم، تحقق من الشبكة وحاول مرة أخرى.';
      case DioExceptionType.connectionError:
        return 'تعذّر الاتصال بالخادم، تأكد من اتصالك بالإنترنت.';
      case DioExceptionType.badCertificate:
        return 'شهادة الخادم غير موثوقة، تعذّر إتمام الاتصال.';
      case DioExceptionType.cancel:
        return 'تم إلغاء الطلب.';
      case DioExceptionType.badResponse:
        return _fromResponse(error.response);
      case DioExceptionType.unknown:
        return 'حدث خطأ في الاتصال، حاول مرة أخرى.';
    }
  }

  static String _fromResponse(Response<dynamic>? response) {
    final statusCode = response?.statusCode ?? 0;
    final data = response?.data;

    if (data is Map) {
      final message = _extractMessage(data);
      if (message != null) {
        return message;
      }
    }

    if (data is String) {
      final text = data.trim();
      // صفحات HTML أو الرسائل الطويلة لا تُعرض للمستخدم كما هي.
      if (text.isNotEmpty &&
          text.length < 200 &&
          !text.startsWith('<!DOCTYPE') &&
          !text.startsWith('<html')) {
        return text;
      }
    }

    return _statusMessage(statusCode);
  }

  /// يستخرج أول رسالة مفهومة من جسم الاستجابة.
  static String? _extractMessage(Map<dynamic, dynamic> data) {
    final errors = data['errors'];
    if (errors is List && errors.isNotEmpty) {
      final messages = errors
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }
    if (errors is Map && errors.isNotEmpty) {
      final messages = <String>[];
      for (final value in errors.values) {
        if (value is List) {
          messages.addAll(
            value
                .map((item) => item.toString().trim())
                .where((item) => item.isNotEmpty),
          );
        } else if (value != null) {
          final text = value.toString().trim();
          if (text.isNotEmpty) {
            messages.add(text);
          }
        }
      }
      if (messages.isNotEmpty) {
        return messages.join('\n');
      }
    }

    for (final key in const ['detail', 'message', 'title']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }

    return null;
  }

  static String _statusMessage(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'البيانات المُرسلة غير صحيحة، تحقق منها وحاول مرة أخرى.';
      case 401:
        return 'بيانات الدخول غير صحيحة أو انتهت صلاحية الجلسة.';
      case 403:
        return 'لا تملك صلاحية لتنفيذ هذا الإجراء.';
      case 404:
        return 'العنصر المطلوب غير موجود.';
      case 409:
        return 'هذا العنصر موجود مسبقاً.';
      case 500:
      case 502:
      case 503:
        return 'حدث خطأ في الخادم، حاول لاحقاً.';
      default:
        return 'فشل الطلب، رمز الحالة: $statusCode.';
    }
  }
}

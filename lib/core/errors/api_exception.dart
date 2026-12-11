/// استثناء يحمل رسالة خطأ جاهزة للعرض للمستخدم.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// رسالة الخطأ الجاهزة للعرض.
  final String message;

  /// Status code of the failed response, or null when no response arrived.
  final int? statusCode;

  /// True for a 4xx response, meaning the server rejected the request itself.
  bool get isClientError {
    final code = statusCode;
    return code != null && code >= 400 && code < 500;
  }

  @override
  String toString() => message;
}

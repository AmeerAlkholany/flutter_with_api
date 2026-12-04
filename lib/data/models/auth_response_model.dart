/// استجابة تسجيل الدخول القادمة من `POST /api/auth/login`.
class AuthResponseModel {
  const AuthResponseModel({
    required this.accessToken,
    required this.email,
    this.refreshToken,
    this.fullName,
    this.expiration,
  });

  /// يُطابق الحقل `token` في استجابة الخادم.
  final String accessToken;
  final String email;
  final String? refreshToken;
  final String? fullName;
  final String? expiration;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    // توحيد أسماء الحقول لتجنّب اختلاف حالة الأحرف بين الخوادم.
    final data = <String, dynamic>{
      for (final entry in json.entries) entry.key.toLowerCase(): entry.value,
    };

    final token = _asString(data['token']) ?? _asString(data['accesstoken']);
    if (token == null) {
      throw const FormatException('Missing token');
    }

    return AuthResponseModel(
      accessToken: token,
      email: _asString(data['email']) ?? '',
      refreshToken: _asString(data['refreshtoken']),
      fullName: _asString(data['fullname']),
      expiration: _asString(data['expiration']) ?? _asString(data['expiresat']),
    );
  }

  static String? _asString(Object? value) {
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }
}

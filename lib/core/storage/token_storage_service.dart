import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

/// خدمة حفظ بيانات الجلسة (التوكن وبيانات المستخدم) باستخدام GetStorage.
///
/// يجب استدعاء `await GetStorage.init()` في `main` قبل استخدام هذه الخدمة.
class TokenStorageService extends GetxService {
  TokenStorageService({GetStorage? box}) : _box = box ?? GetStorage();

  static const String _accessTokenKey = 'accessToken';
  static const String _refreshTokenKey = 'refreshToken';
  static const String _userEmailKey = 'userEmail';
  static const String _userFullNameKey = 'userFullName';
  static const String _tokenExpirationKey = 'tokenExpiration';

  final GetStorage _box;

  String? get accessToken => _read(_accessTokenKey);

  String? get refreshToken => _read(_refreshTokenKey);

  String? get userEmail => _read(_userEmailKey);

  String? get userFullName => _read(_userFullNameKey);

  String? get tokenExpiration => _read(_tokenExpirationKey);

  /// يعتبر المستخدم مسجلاً للدخول إذا وُجد توكن غير فارغ ولم تنتهِ صلاحيته.
  bool get isLoggedIn {
    final token = accessToken;
    if (token == null) {
      return false;
    }

    final expiration = tokenExpiration;
    if (expiration == null) {
      return true;
    }

    final parsed = DateTime.tryParse(expiration);
    if (parsed == null) {
      return true;
    }

    return parsed.isAfter(DateTime.now());
  }

  void saveAuthData({
    required String accessToken,
    required String email,
    String? refreshToken,
    String? fullName,
    String? expiration,
  }) {
    _box.write(_accessTokenKey, accessToken);
    _box.write(_userEmailKey, email);
    _writeOrRemove(_refreshTokenKey, refreshToken);
    _writeOrRemove(_userFullNameKey, fullName);
    _writeOrRemove(_tokenExpirationKey, expiration);
  }

  Future<void> clearAll() => _box.erase();

  void _writeOrRemove(String key, String? value) {
    if (value == null || value.isEmpty) {
      _box.remove(key);
    } else {
      _box.write(key, value);
    }
  }

  String? _read(String key) {
    final value = _box.read(key);
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }
}

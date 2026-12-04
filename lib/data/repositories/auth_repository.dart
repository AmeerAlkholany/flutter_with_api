import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/dio_client.dart';
import '../models/auth_response_model.dart';

/// يتعامل مع نقاط النهاية الخاصة بالمصادقة في الـ API.
class AuthRepository {
  AuthRepository(this._client);

  final DioClient _client;

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      await _client.dio.post<dynamic>(
        ApiConstants.register,
        data: <String, dynamic>{
          'fullName': fullName,
          'email': email,
          'password': password,
        },
      );
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    }
  }

  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _client.dio.post<dynamic>(
        ApiConstants.login,
        data: <String, dynamic>{'email': email, 'password': password},
      );

      final data = response.data;
      if (data is! Map) {
        throw const ApiException('تعذّر قراءة استجابة تسجيل الدخول.');
      }

      return AuthResponseModel.fromJson(Map<String, dynamic>.from(data));
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    } on FormatException {
      throw const ApiException('تعذّر قراءة استجابة تسجيل الدخول.');
    }
  }
}

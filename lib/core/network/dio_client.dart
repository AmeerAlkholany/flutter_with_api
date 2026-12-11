import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../constants/api_constants.dart';
import '../storage/token_storage_service.dart';
import 'auth_interceptor.dart';

/// غلاف حول [Dio] يضبط الإعدادات الأساسية والـ Interceptors.
class DioClient {
  DioClient({required TokenStorageService tokenStorage})
    : dio = Dio(_baseOptions) {
    dio.interceptors.add(AuthInterceptor(tokenStorage: tokenStorage));
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(requestBody: true, responseBody: true),
      );
    }
  }

  final Dio dio;

  static final BaseOptions _baseOptions = BaseOptions(
    baseUrl: ApiConstants.baseUrl,
    connectTimeout: ApiConstants.connectTimeout,
    receiveTimeout: ApiConstants.receiveTimeout,
    sendTimeout: ApiConstants.sendTimeout,
    responseType: ResponseType.json,
    headers: <String, dynamic>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  );
}

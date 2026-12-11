import 'package:api_flutter/core/network/api_error_handler.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  RequestOptions options() => RequestOptions(path: '/api/Categories');

  DioException badResponse(int statusCode, Object? data) {
    return DioException(
      requestOptions: options(),
      type: DioExceptionType.badResponse,
      response: Response<dynamic>(
        requestOptions: options(),
        statusCode: statusCode,
        data: data,
      ),
    );
  }

  group('ApiErrorHandler', () {
    test('reports a timeout when the connection times out', () {
      final error = DioException(
        requestOptions: options(),
        type: DioExceptionType.connectionTimeout,
      );

      expect(ApiErrorHandler.handle(error), contains('مهلة'));
    });

    test('reports a network problem when there is no connection', () {
      final error = DioException(
        requestOptions: options(),
        type: DioExceptionType.connectionError,
      );

      expect(ApiErrorHandler.handle(error), contains('الإنترنت'));
    });

    test('joins the validation errors of a ProblemDetails response', () {
      final error = badResponse(400, <String, dynamic>{
        'title': 'One or more validation errors occurred.',
        'errors': <String, dynamic>{
          'Email': <String>['البريد الإلكتروني مستخدم مسبقاً'],
          'Password': <String>['كلمة المرور قصيرة جداً'],
        },
      });

      final message = ApiErrorHandler.handle(error);

      expect(message, contains('البريد الإلكتروني مستخدم مسبقاً'));
      expect(message, contains('كلمة المرور قصيرة جداً'));
      expect(message, isNot(contains('validation errors')));
    });

    test('prefers detail over title in a ProblemDetails response', () {
      final error = badResponse(400, <String, dynamic>{
        'title': 'Bad Request',
        'detail': 'اسم القسم مطلوب.',
      });

      expect(ApiErrorHandler.handle(error), 'اسم القسم مطلوب.');
    });

    test('reads the message returned by the API', () {
      final error = badResponse(409, <String, dynamic>{
        'message': 'يوجد قسم بهذا الاسم بالفعل.',
      });

      expect(ApiErrorHandler.handle(error), 'يوجد قسم بهذا الاسم بالفعل.');
    });

    test('extracts list errors from ASP.NET Identity responses', () {
      final error = badResponse(400, <String, dynamic>{
        'message': 'User registration failed.',
        'errors': <String>[
          "Passwords must have at least one uppercase ('A'-'Z').",
        ],
      });

      expect(
        ApiErrorHandler.handle(error),
        "Passwords must have at least one uppercase ('A'-'Z').",
      );
    });

    test('falls back to the status message when the body is empty', () {
      final error = badResponse(404, null);

      expect(ApiErrorHandler.handle(error), contains('غير موجود'));
    });

    test('does not show an HTML error page to the user', () {
      final error = badResponse(500, '<!DOCTYPE html><html></html>');

      expect(ApiErrorHandler.handle(error), contains('الخادم'));
      expect(ApiErrorHandler.handle(error), isNot(contains('DOCTYPE')));
    });

    test('handles errors that are not DioExceptions', () {
      expect(ApiErrorHandler.handle(StateError('boom')), contains('غير متوقع'));
    });
  });
}

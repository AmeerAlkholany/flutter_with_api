import 'package:dio/dio.dart';

import '../../core/constants/api_constants.dart';
import '../../core/errors/api_exception.dart';
import '../../core/network/api_error_handler.dart';
import '../../core/network/dio_client.dart';
import '../models/category_model.dart';

/// عمليات CRUD الكاملة على الأقسام.
class CategoryRepository {
  CategoryRepository(this._client);

  final DioClient _client;

  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await _client.dio.get<dynamic>(ApiConstants.categories);
      final items = _extractList(response.data);
      return items.map(CategoryModel.fromJson).toList();
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    } on FormatException {
      throw const ApiException('تعذّر قراءة قائمة الأقسام.');
    }
  }

  /// Creates the category on the server.
  ///
  /// Returns the stored category when the server answers with a body, and
  /// null when it answers without one (e.g. 204 No Content).
  Future<CategoryModel?> createCategory({
    required String name,
    String? description,
  }) async {
    try {
      final response = await _client.dio.post<dynamic>(
        ApiConstants.categories,
        data: <String, dynamic>{'name': name, 'description': description},
      );
      return _extractObject(response.data);
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    }
  }

  /// يقرأ كائن قسم واحد من جسم الاستجابة، سواء مباشرة أو داخل `data`.
  static CategoryModel? _extractObject(Object? data) {
    if (data is Map) {
      final nested = data['data'];
      final source = nested is Map ? nested : data;
      return CategoryModel.fromJson(
        Map<String, dynamic>.from(source as Map<dynamic, dynamic>),
      );
    }
    return null;
  }

  Future<void> updateCategory({
    required int id,
    required String name,
    String? description,
  }) async {
    try {
      // يعيد الخادم 204 No Content، لذلك لا نقرأ جسم الاستجابة.
      await _client.dio.put<dynamic>(
        '${ApiConstants.categories}/$id',
        data: <String, dynamic>{
          'id': id,
          'name': name,
          'description': description,
        },
      );
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    }
  }

  Future<void> deleteCategory(int id) async {
    try {
      await _client.dio.delete<dynamic>('${ApiConstants.categories}/$id');
    } on DioException catch (error) {
      throw ApiException(ApiErrorHandler.handle(error));
    }
  }

  /// يقبل الاستجابة كقائمة مباشرة أو مغلّفة داخل `data` أو `items`.
  static List<Map<String, dynamic>> _extractList(Object? data) {
    if (data is List) {
      return _asMaps(data);
    }
    if (data is Map) {
      for (final key in const <String>['data', 'items', 'categories']) {
        final value = data[key];
        if (value is List) {
          return _asMaps(value);
        }
      }
    }
    throw const FormatException('Unexpected categories response');
  }

  static List<Map<String, dynamic>> _asMaps(List<dynamic> items) {
    return items
        .whereType<Map<dynamic, dynamic>>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }
}

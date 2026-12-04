import 'package:api_flutter/data/models/auth_response_model.dart';
import 'package:api_flutter/data/models/category_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CategoryModel', () {
    test('parses the usual payload', () {
      final category = CategoryModel.fromJson(<String, dynamic>{
        'id': 3,
        'name': 'إلكترونيات',
        'description': 'أجهزة إلكترونية',
      });

      expect(category.id, 3);
      expect(category.name, 'إلكترونيات');
      expect(category.description, 'أجهزة إلكترونية');
    });

    test('accepts a numeric string id and a missing description', () {
      final category = CategoryModel.fromJson(<String, dynamic>{
        'Id': '12',
        'Name': '  مواد غذائية  ',
      });

      expect(category.id, 12);
      expect(category.name, 'مواد غذائية');
      expect(category.description, isNull);
    });

    test('treats an empty description as null', () {
      final category = CategoryModel.fromJson(<String, dynamic>{
        'id': 1,
        'name': 'أثاث',
        'description': '   ',
      });

      expect(category.description, isNull);
    });

    test('includes the id in the update payload', () {
      const category = CategoryModel(id: 7, name: 'كتب');

      expect(category.toJson(), <String, dynamic>{
        'id': 7,
        'name': 'كتب',
        'description': null,
      });
      expect(category.toRequestJson(), <String, dynamic>{
        'name': 'كتب',
        'description': null,
      });
    });
  });

  group('AuthResponseModel', () {
    test('maps the login response', () {
      final auth = AuthResponseModel.fromJson(<String, dynamic>{
        'token': 'abc.def',
        'expiration': '2030-01-01T00:00:00Z',
        'email': 'user@example.com',
        'fullName': 'مستخدم تجريبي',
      });

      expect(auth.accessToken, 'abc.def');
      expect(auth.email, 'user@example.com');
      expect(auth.fullName, 'مستخدم تجريبي');
      expect(auth.expiration, '2030-01-01T00:00:00Z');
    });

    test('accepts PascalCase keys', () {
      final auth = AuthResponseModel.fromJson(<String, dynamic>{
        'Token': 'xyz',
        'Email': 'admin@example.com',
        'FullName': 'أدمن',
        'Expiration': '2030-01-01T00:00:00Z',
      });

      expect(auth.accessToken, 'xyz');
      expect(auth.email, 'admin@example.com');
      expect(auth.fullName, 'أدمن');
    });

    test('throws when the response has no token', () {
      expect(
        () => AuthResponseModel.fromJson(<String, dynamic>{'email': 'a@b.com'}),
        throwsFormatException,
      );
    });
  });
}

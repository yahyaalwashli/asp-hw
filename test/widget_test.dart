import 'package:asp_hw/core/network/api_error_handler.dart';
import 'package:asp_hw/features/auth/models/auth_response.dart';
import 'package:asp_hw/features/products/models/product_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ApiErrorHandler parses ASP.NET ProblemDetails validation errors', () {
    final dioError = DioException(
      requestOptions: RequestOptions(path: '/api/Products'),
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: RequestOptions(path: '/api/Products'),
        statusCode: 400,
        data: {
          'title': 'One or more validation errors occurred.',
          'errors': {
            'Name': ['The Name field is required.'],
          },
        },
      ),
    );

    final handled = ApiErrorHandler.handle(dioError);
    expect(handled.statusCode, 400);
    expect(handled.message, contains('The Name field is required.'));
  });

  test('AuthResponse parses token and user fields', () {
    final auth = AuthResponse.fromJson({
      'token': 'jwt_abc',
      'userId': 'u1',
      'email': 'yahya@example.com',
      'fullName': 'Yahya',
    });

    expect(auth.accessToken, 'jwt_abc');
    expect(auth.email, 'yahya@example.com');
    expect(auth.fullName, 'Yahya');
  });

  test('ProductModel parses JSON and Hive map with SyncStatus correctly', () {
    final product = ProductModel.fromJson({
      'id': 5,
      'name': 'Keyboard',
      'description': 'Mechanical',
      'price': 99.5,
      'quantity': 4,
    });

    expect(product.id, 5);
    expect(product.name, 'Keyboard');
    expect(product.price, 99.5);
    expect(product.quantity, 4);
    expect(product.syncStatus, SyncStatus.synced);

    final pending = product.copyWith(syncStatus: SyncStatus.pendingUpdate);
    final restored = ProductModel.fromMap(pending.toMap());
    expect(restored.syncStatus, SyncStatus.pendingUpdate);
    expect(restored.name, 'Keyboard');
  });
}

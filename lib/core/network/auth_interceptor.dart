import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../constants/api_constants.dart';
import '../routes/app_routes.dart';
import '../storage/token_storage_service.dart';

class AuthInterceptor extends Interceptor {
  final TokenStorageService _tokenStorage;

  AuthInterceptor(this._tokenStorage);

  bool _isAuthEndpoint(String path) {
    final normalized = path.toLowerCase();
    return normalized.contains(ApiConstants.login.toLowerCase()) ||
        normalized.contains(ApiConstants.register.toLowerCase());
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (!_isAuthEndpoint(options.path)) {
      final token = _tokenStorage.accessToken;
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    if (statusCode == 401 && !_isAuthEndpoint(err.requestOptions.path)) {
      await _tokenStorage.clearSession();

      if (Get.currentRoute != AppRoutes.login &&
          Get.currentRoute != AppRoutes.register) {
        Get.offAllNamed(AppRoutes.login);
        Get.snackbar(
          'انتهت الجلسة',
          'يرجى تسجيل الدخول مجدداً للمتابعة.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    }

    handler.next(err);
  }
}

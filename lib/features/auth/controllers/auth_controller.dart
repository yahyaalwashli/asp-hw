import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/network/api_error_handler.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/storage/token_storage_service.dart';
import '../repositories/auth_repository.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository;
  final TokenStorageService _tokenStorage;

  AuthController(this._authRepository, this._tokenStorage);

  final RxBool isLoading = false.obs;
  final RxBool obscurePassword = true.obs;
  final RxnString errorMessage = RxnString();

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final response = await _authRepository.login(
        email: email,
        password: password,
      );

      await _tokenStorage.saveSession(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        userEmail: response.email.isNotEmpty ? response.email : email.trim(),
        fullName: response.fullName,
      );

      Get.offAllNamed(AppRoutes.products);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      _showErrorSnackbar(e.message);
    } catch (e) {
      final handled = ApiErrorHandler.handle(e);
      errorMessage.value = handled.message;
      _showErrorSnackbar(handled.message);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      final response = await _authRepository.register(
        fullName: fullName,
        email: email,
        password: password,
      );

      await _tokenStorage.saveSession(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
        userEmail: response.email.isNotEmpty ? response.email : email.trim(),
        fullName: response.fullName.isNotEmpty ? response.fullName : fullName.trim(),
      );

      Get.offAllNamed(AppRoutes.products);
    } on ApiException catch (e) {
      errorMessage.value = e.message;
      _showErrorSnackbar(e.message);
    } catch (e) {
      final handled = ApiErrorHandler.handle(e);
      errorMessage.value = handled.message;
      _showErrorSnackbar(handled.message);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _tokenStorage.clearSession();
    Get.offAllNamed(AppRoutes.login);
  }

  void _showErrorSnackbar(String message) {
    Get.snackbar(
      'خطأ في المصادقة',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }
}

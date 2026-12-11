import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../storage/token_storage_service.dart';

/// Protects private routes and supports Auto-Login redirection.
class AuthGuardMiddleware extends GetMiddleware {
  final bool requireAuth;

  AuthGuardMiddleware({this.requireAuth = true, super.priority = 1});

  @override
  RouteSettings? redirect(String? route) {
    final storage = Get.find<TokenStorageService>();
    final isAuthenticated = storage.hasToken;

    if (requireAuth && !isAuthenticated) {
      return const RouteSettings(name: AppRoutes.login);
    }

    if (!requireAuth && isAuthenticated) {
      return const RouteSettings(name: AppRoutes.products);
    }

    return null;
  }
}

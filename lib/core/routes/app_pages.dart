import 'package:get/get.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/views/login_view.dart';
import '../../features/auth/views/register_view.dart';
import '../../features/products/controllers/product_controller.dart';
import '../../features/products/data/local/product_local_source.dart';
import '../../features/products/repositories/product_repository.dart';
import '../../features/products/views/products_view.dart';
import '../middleware/auth_guard_middleware.dart';
import '../network/dio_client.dart';
import '../network/network_service.dart';
import '../storage/token_storage_service.dart';
import 'app_routes.dart';

class AppPages {
  AppPages._();

  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      middlewares: [AuthGuardMiddleware(requireAuth: false)],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<AuthController>()) {
          Get.lazyPut(
            () => AuthController(
              Get.find<AuthRepository>(),
              Get.find<TokenStorageService>(),
            ),
          );
        }
      }),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      middlewares: [AuthGuardMiddleware(requireAuth: false)],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<AuthController>()) {
          Get.lazyPut(
            () => AuthController(
              Get.find<AuthRepository>(),
              Get.find<TokenStorageService>(),
            ),
          );
        }
      }),
    ),
    GetPage(
      name: AppRoutes.products,
      page: () => const ProductsView(),
      middlewares: [AuthGuardMiddleware(requireAuth: true)],
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<AuthController>()) {
          Get.lazyPut(
            () => AuthController(
              Get.find<AuthRepository>(),
              Get.find<TokenStorageService>(),
            ),
          );
        }
        Get.lazyPut(
          () => ProductRepository(
            Get.find<DioClient>(),
            Get.find<ProductLocalSource>(),
            Get.find<NetworkService>(),
          ),
        );
        Get.lazyPut(
          () => ProductController(
            Get.find<ProductRepository>(),
            Get.find<TokenStorageService>(),
            Get.find<NetworkService>(),
          ),
        );
      }),
    ),
  ];
}

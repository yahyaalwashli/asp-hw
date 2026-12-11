import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'core/network/dio_client.dart';
import 'core/network/network_service.dart';
import 'core/routes/app_pages.dart';
import 'core/routes/app_routes.dart';
import 'core/storage/token_storage_service.dart';
import 'core/widgets/global_connection_banner.dart';
import 'features/auth/repositories/auth_repository.dart';
import 'features/products/data/local/drift/drift_product_local_source.dart';
import 'features/products/data/local/hive/hive_product_local_source.dart';
import 'features/products/data/local/product_local_source.dart';

/// Toggle between Drift (SQLite) and Hive (NoSQL) with a single line.
/// false => Drift (SQLite) | true => Hive (NoSQL)
const bool useHiveStorage = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Initialize persistent token storage & real network monitor
  final tokenStorage = await Get.putAsync(() => TokenStorageService().init());
  await Get.putAsync(() => NetworkService().init());

  // 2. Initialize Dual Local Storage (Drift or Hive) via abstract interface
  final ProductLocalSource localSource =
      useHiveStorage ? HiveProductLocalSource() : DriftProductLocalSource();
  await localSource.init();
  Get.put<ProductLocalSource>(localSource, permanent: true);

  // 3. Initialize HTTP client & Auth repository
  final dioClient = Get.put(DioClient(tokenStorage), permanent: true);
  Get.put(AuthRepository(dioClient), permanent: true);

  runApp(AspHwApp(isAuthenticated: tokenStorage.hasToken));
}

class AspHwApp extends StatelessWidget {
  final bool isAuthenticated;

  const AspHwApp({super.key, required this.isAuthenticated});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'ASP.NET + Flutter Offline-First',
      debugShowCheckedModeBanner: false,
      textDirection: TextDirection.rtl,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      builder: (context, child) {
        return GlobalConnectionBanner(
          child: child ?? const SizedBox.shrink(),
        );
      },
      initialRoute: isAuthenticated ? AppRoutes.products : AppRoutes.login,
      getPages: AppPages.routes,
    );
  }
}

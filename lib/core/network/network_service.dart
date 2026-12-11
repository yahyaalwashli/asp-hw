import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../constants/api_constants.dart';

class NetworkService extends GetxService {
  final Connectivity _connectivity = Connectivity();
  late final Dio _probeDio;
  StreamSubscription<List<ConnectivityResult>>? _subscription;

  final RxBool isOnline = true.obs;
  final RxBool isChecking = false.obs;
  final RxBool isSyncingGlobal = false.obs;

  Future<NetworkService> init() async {
    _probeDio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
        sendTimeout: const Duration(seconds: 5),
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    await checkNow();

    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      _evaluateConnectivity(results);
    });

    return this;
  }

  Future<bool> checkNow() async {
    isChecking.value = true;
    try {
      final results = await _connectivity.checkConnectivity();
      return await _evaluateConnectivity(results);
    } finally {
      isChecking.value = false;
    }
  }

  Future<bool> _evaluateConnectivity(List<ConnectivityResult> results) async {
    final hasInterface =
        results.isNotEmpty && !results.every((r) => r == ConnectivityResult.none);

    if (!hasInterface) {
      isOnline.value = false;
      return false;
    }

    final reachable = await _probeServerHead();
    isOnline.value = reachable;
    return reachable;
  }

  /// Performs a real HTTP HEAD check against the live backend server.
  Future<bool> _probeServerHead() async {
    try {
      final response = await _probeDio.head<dynamic>('/swagger/v1/swagger.json');
      return response.statusCode != null && response.statusCode! < 500;
    } on DioException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _probeDio.close();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/network/api_error_handler.dart';
import '../../../core/network/network_service.dart';
import '../../../core/storage/token_storage_service.dart';
import '../models/product_model.dart';
import '../repositories/product_repository.dart';

class ProductController extends GetxController {
  final ProductRepository _repository;
  final TokenStorageService _tokenStorage;
  final NetworkService _network;

  ProductController(this._repository, this._tokenStorage, this._network);

  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxInt pendingDeleteCount = 0.obs;
  final RxnString errorMessage = RxnString();

  Worker? _connectivityWorker;

  String get userEmail => _tokenStorage.userEmail ?? '';
  String get storageEngineName => _repository.storageEngineName;
  bool get isOnline => _network.isOnline.value;

  int get totalCount => products.length;
  int get syncedCount =>
      products.where((p) => p.syncStatus == SyncStatus.synced).length;
  int get pendingCount =>
      products.where((p) => p.syncStatus != SyncStatus.synced).length +
      pendingDeleteCount.value;

  @override
  void onInit() {
    super.onInit();

    // Auto-sync whenever connectivity is restored
    _connectivityWorker = ever<bool>(_network.isOnline, (online) {
      if (online) {
        syncNow(showFeedback: false);
      }
    });

    _initialLoad();
  }

  @override
  void onClose() {
    _connectivityWorker?.dispose();
    super.onClose();
  }

  Future<void> _initialLoad() async {
    isLoading.value = true;
    errorMessage.value = null;

    try {
      await _reloadFromLocal();
      if (_network.isOnline.value) {
        await syncNow(showFeedback: false);
      }
    } catch (e) {
      errorMessage.value = ApiErrorHandler.handle(e).message;
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _reloadFromLocal() async {
    final visible = await _repository.getLocalVisible();
    final pending = await _repository.getLocalPending();
    products.assignAll(visible);
    pendingDeleteCount.value =
        pending.where((p) => p.syncStatus == SyncStatus.pendingDelete).length;
  }

  Future<void> syncNow({bool showFeedback = true}) async {
    if (isSyncing.value) return;

    final online = await _network.checkNow();
    if (!online) {
      await _reloadFromLocal();
      if (showFeedback) {
        _showInfo('أنت غير متصل حالياً — تم عرض البيانات المحفوظة محلياً.');
      }
      return;
    }

    isSyncing.value = true;
    _network.isSyncingGlobal.value = true;
    errorMessage.value = null;

    try {
      final report = await _repository.sync();
      await _reloadFromLocal();

      if (report.warnings.isNotEmpty) {
        _showError(report.warnings.join('\n'));
      } else if (showFeedback) {
        _showSuccess(
          'اكتملت المزامنة (رُفع: ${report.pushedCount}، جُلب: ${report.pulledCount})',
        );
      }
    } on ApiException catch (e) {
      if (products.isEmpty) {
        errorMessage.value = e.message;
      }
      if (showFeedback) {
        _showError(e.message);
      }
    } catch (e) {
      final handled = ApiErrorHandler.handle(e);
      if (products.isEmpty) {
        errorMessage.value = handled.message;
      }
      if (showFeedback) {
        _showError(handled.message);
      }
    } finally {
      isSyncing.value = false;
      _network.isSyncingGlobal.value = false;
    }
  }

  Future<bool> createProduct({
    required String name,
    String? description,
    required double price,
    required int quantity,
  }) async {
    isSubmitting.value = true;
    try {
      final saved = await _repository.create(
        name: name,
        description: description,
        price: price,
        quantity: quantity,
      );
      await _reloadFromLocal();
      if (saved.isSynced) {
        _showSuccess('تمت إضافة "${saved.name}" ومزامنته مع الخادم');
      } else {
        _showInfo('تم حفظ "${saved.name}" محلياً بانتظار المزامنة');
      }
      return true;
    } on ApiException catch (e) {
      await _reloadFromLocal();
      _showError('تم التراجع (Rollback): ${e.message}');
      return false;
    } catch (e) {
      await _reloadFromLocal();
      _showError(ApiErrorHandler.handle(e).message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> updateProduct({
    required ProductModel previous,
    required String name,
    String? description,
    required double price,
    required int quantity,
  }) async {
    isSubmitting.value = true;
    try {
      final saved = await _repository.update(
        previous: previous,
        name: name,
        description: description,
        price: price,
        quantity: quantity,
      );
      await _reloadFromLocal();
      if (saved.isSynced) {
        _showSuccess('تم تحديث "${saved.name}" ومزامنته مع الخادم');
      } else {
        _showInfo('تم حفظ تعديل "${saved.name}" محلياً بانتظار المزامنة');
      }
      return true;
    } on ApiException catch (e) {
      await _reloadFromLocal();
      _showError('تم التراجع (Rollback): ${e.message}');
      return false;
    } catch (e) {
      await _reloadFromLocal();
      _showError(ApiErrorHandler.handle(e).message);
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Dual Delete Option 1: Remove from phone only.
  Future<void> deleteLocalOnly(ProductModel product) async {
    isSubmitting.value = true;
    try {
      await _repository.deleteLocalOnly(product.id);
      await _reloadFromLocal();
      _showInfo('تمت إزالة "${product.name}" من الهاتف فقط');
    } finally {
      isSubmitting.value = false;
    }
  }

  /// Dual Delete Option 2: Delete permanently from phone and server.
  Future<void> deleteEverywhere(ProductModel product) async {
    isSubmitting.value = true;
    try {
      await _repository.deleteEverywhere(product);
      await _reloadFromLocal();
      if (_network.isOnline.value) {
        _showSuccess('تم حذف "${product.name}" نهائياً من الهاتف والخادم');
      } else {
        _showInfo('تمت جدولة حذف "${product.name}" نهائياً عند عودة الاتصال');
      }
    } on ApiException catch (e) {
      await _reloadFromLocal();
      _showError('تم التراجع (Rollback): ${e.message}');
    } finally {
      isSubmitting.value = false;
    }
  }

  void _showSuccess(String message) {
    Get.snackbar(
      'نجاح',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.green.shade700,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }

  void _showInfo(String message) {
    Get.snackbar(
      'تخزين محلي',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.blue.shade700,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }

  void _showError(String message) {
    Get.snackbar(
      'خطأ',
      message,
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: Colors.red.shade700,
      colorText: Colors.white,
      margin: const EdgeInsets.all(12),
    );
  }
}

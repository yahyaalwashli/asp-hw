import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_error_handler.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/network/network_service.dart';
import '../data/local/product_local_source.dart';
import '../models/product_model.dart';

class SyncReport {
  final int pushedCount;
  final int rolledBackCount;
  final int pulledCount;
  final List<String> warnings;

  const SyncReport({
    this.pushedCount = 0,
    this.rolledBackCount = 0,
    this.pulledCount = 0,
    this.warnings = const [],
  });
}

class ProductRepository {
  final DioClient _dioClient;
  final ProductLocalSource _localSource;
  final NetworkService _networkService;

  ProductRepository(
    this._dioClient,
    this._localSource,
    this._networkService,
  );

  String get storageEngineName => _localSource.engineName;

  bool _isClient4xx(ApiException e) =>
      e.statusCode != null && e.statusCode! >= 400 && e.statusCode! < 500;

  int _generateTempId() {
    // Negative 32-bit-safe unique temporary ID for locally created items.
    return -(DateTime.now().microsecondsSinceEpoch % 2000000000);
  }

  Future<List<ProductModel>> getLocalVisible() => _localSource.getAllVisible();

  Future<List<ProductModel>> getLocalPending() => _localSource.getPending();

  /// Local-First Create with immediate push when online and Rollback on 4xx.
  Future<ProductModel> create({
    required String name,
    String? description,
    required double price,
    required int quantity,
  }) async {
    final tempId = _generateTempId();
    final localItem = ProductModel(
      id: tempId,
      name: name.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      price: price,
      quantity: quantity,
      createdAt: DateTime.now().toUtc(),
      syncStatus: SyncStatus.pendingCreate,
    );

    // 1. Save locally first
    await _localSource.upsert(localItem);

    // 2. If offline, return local pending item immediately
    if (!_networkService.isOnline.value) {
      return localItem;
    }

    // 3. Try pushing to remote server
    try {
      final response = await _dioClient.dio.post(
        ApiConstants.products,
        data: localItem.toPayload(),
      );
      final serverItem =
          ProductModel.fromJson(response.data as Map<String, dynamic>);

      await _localSource.deleteById(tempId);
      await _localSource.upsert(serverItem);
      return serverItem;
    } catch (e) {
      final apiError = ApiErrorHandler.handle(e);
      if (_isClient4xx(apiError)) {
        // Rollback local insert on 4xx client error
        await _localSource.deleteById(tempId);
        throw apiError;
      }
      // Network/5xx error: keep locally as pendingCreate
      return localItem;
    }
  }

  /// Local-First Update with snapshot Rollback on 4xx.
  Future<ProductModel> update({
    required ProductModel previous,
    required String name,
    String? description,
    required double price,
    required int quantity,
  }) async {
    final nextStatus = previous.syncStatus == SyncStatus.pendingCreate
        ? SyncStatus.pendingCreate
        : SyncStatus.pendingUpdate;

    final updatedLocal = previous.copyWith(
      name: name.trim(),
      description:
          description?.trim().isEmpty == true ? null : description?.trim(),
      clearDescription: description?.trim().isEmpty == true,
      price: price,
      quantity: quantity,
      updatedAt: DateTime.now().toUtc(),
      syncStatus: nextStatus,
    );

    // 1. Save locally first
    await _localSource.upsert(updatedLocal);

    // 2. If offline or never created on server yet, keep local pending state
    if (!_networkService.isOnline.value ||
        nextStatus == SyncStatus.pendingCreate) {
      return updatedLocal;
    }

    // 3. Push update to server
    try {
      final response = await _dioClient.dio.put(
        '${ApiConstants.products}/${previous.id}',
        data: updatedLocal.toPayload(),
      );
      final serverItem =
          ProductModel.fromJson(response.data as Map<String, dynamic>);
      await _localSource.upsert(serverItem);
      return serverItem;
    } catch (e) {
      final apiError = ApiErrorHandler.handle(e);
      if (_isClient4xx(apiError)) {
        // Rollback to previous snapshot on 4xx error
        await _localSource.upsert(previous);
        throw apiError;
      }
      // Network/5xx error: keep locally as pendingUpdate
      return updatedLocal;
    }
  }

  /// Dual Delete Option 1: Remove from phone ONLY (leaves server untouched).
  Future<void> deleteLocalOnly(int id) async {
    await _localSource.deleteById(id);
  }

  /// Dual Delete Option 2: Delete permanently from phone AND server.
  Future<void> deleteEverywhere(ProductModel product) async {
    // If never uploaded to server, simply delete locally.
    if (product.syncStatus == SyncStatus.pendingCreate || product.id < 0) {
      await _localSource.deleteById(product.id);
      return;
    }

    // 1. Mark locally as pendingDelete first
    final pendingDeleteItem =
        product.copyWith(syncStatus: SyncStatus.pendingDelete);
    await _localSource.upsert(pendingDeleteItem);

    // 2. If offline, keep pendingDelete for next sync()
    if (!_networkService.isOnline.value) {
      return;
    }

    // 3. Push delete to server
    try {
      await _dioClient.dio.delete('${ApiConstants.products}/${product.id}');
      await _localSource.deleteById(product.id);
    } catch (e) {
      final apiError = ApiErrorHandler.handle(e);
      if (apiError.statusCode == 404) {
        // Already deleted on server
        await _localSource.deleteById(product.id);
        return;
      }
      if (_isClient4xx(apiError)) {
        // Rollback on 4xx (e.g. 400/403)
        await _localSource.upsert(product);
        throw apiError;
      }
      // Network/5xx: keep pendingDelete
    }
  }

  /// Two-Phase Sync:
  /// Phase 1: Push all pending local mutations (create, update, delete).
  /// Phase 2: Pull latest items from server and merge without overwriting pending items.
  Future<SyncReport> sync() async {
    if (!_networkService.isOnline.value) {
      return const SyncReport();
    }

    var pushedCount = 0;
    var rolledBackCount = 0;
    final warnings = <String>[];

    // === Phase 1: Push Pending ===
    final pendingItems = await _localSource.getPending();
    for (final item in pendingItems) {
      switch (item.syncStatus) {
        case SyncStatus.pendingCreate:
          try {
            final response = await _dioClient.dio.post(
              ApiConstants.products,
              data: item.toPayload(),
            );
            final serverItem =
                ProductModel.fromJson(response.data as Map<String, dynamic>);
            await _localSource.deleteById(item.id);
            await _localSource.upsert(serverItem);
            pushedCount++;
          } catch (e) {
            final apiError = ApiErrorHandler.handle(e);
            if (_isClient4xx(apiError)) {
              await _localSource.deleteById(item.id);
              rolledBackCount++;
              warnings.add('تم التراجع عن إضافة "${item.name}": ${apiError.message}');
            }
          }
          break;

        case SyncStatus.pendingUpdate:
          try {
            final response = await _dioClient.dio.put(
              '${ApiConstants.products}/${item.id}',
              data: item.toPayload(),
            );
            final serverItem =
                ProductModel.fromJson(response.data as Map<String, dynamic>);
            await _localSource.upsert(serverItem);
            pushedCount++;
          } catch (e) {
            final apiError = ApiErrorHandler.handle(e);
            if (apiError.statusCode == 404) {
              await _localSource.deleteById(item.id);
              rolledBackCount++;
              warnings.add('المنتج "${item.name}" لم يعد موجوداً على الخادم.');
            } else if (_isClient4xx(apiError)) {
              // Mark synced so pull phase restores server truth
              await _localSource.upsert(item.copyWith(syncStatus: SyncStatus.synced));
              rolledBackCount++;
              warnings.add('تم التراجع عن تعديل "${item.name}": ${apiError.message}');
            }
          }
          break;

        case SyncStatus.pendingDelete:
          try {
            await _dioClient.dio.delete('${ApiConstants.products}/${item.id}');
            await _localSource.deleteById(item.id);
            pushedCount++;
          } catch (e) {
            final apiError = ApiErrorHandler.handle(e);
            if (apiError.statusCode == 404) {
              await _localSource.deleteById(item.id);
              pushedCount++;
            } else if (_isClient4xx(apiError)) {
              await _localSource.upsert(item.copyWith(syncStatus: SyncStatus.synced));
              rolledBackCount++;
              warnings.add('تعذر حذف "${item.name}": ${apiError.message}');
            }
          }
          break;

        case SyncStatus.synced:
          break;
      }
    }

    // === Phase 2: Pull & Merge ===
    try {
      final response = await _dioClient.dio.get(ApiConstants.products);
      final rawList = response.data as List<dynamic>;
      final remoteItems = rawList
          .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
          .toList();

      final remainingPending = await _localSource.getPending();
      final pendingIds = remainingPending.map((e) => e.id).toSet();
      final remoteIds = remoteItems.map((e) => e.id).toSet();

      // Remove stale synced items that were deleted on the server
      final allLocal = await _localSource.getAllRaw();
      for (final local in allLocal) {
        if (local.syncStatus == SyncStatus.synced &&
            !remoteIds.contains(local.id)) {
          await _localSource.deleteById(local.id);
        }
      }

      // Upsert fresh remote items without overwriting any pending local mutations
      final toUpsert = remoteItems
          .where((remote) => !pendingIds.contains(remote.id))
          .toList();
      if (toUpsert.isNotEmpty) {
        await _localSource.upsertAll(toUpsert);
      }

      return SyncReport(
        pushedCount: pushedCount,
        rolledBackCount: rolledBackCount,
        pulledCount: remoteItems.length,
        warnings: warnings,
      );
    } catch (e) {
      throw ApiErrorHandler.handle(e);
    }
  }
}

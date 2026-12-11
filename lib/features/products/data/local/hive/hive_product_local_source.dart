import 'package:hive_flutter/hive_flutter.dart';

import '../../../models/product_model.dart';
import '../product_local_source.dart';

class HiveProductLocalSource implements ProductLocalSource {
  static const String _boxName = 'products_offline_box';
  Box<Map<dynamic, dynamic>>? _box;

  @override
  String get engineName => 'Hive (NoSQL)';

  @override
  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox<Map<dynamic, dynamic>>(_boxName);
  }

  Box<Map<dynamic, dynamic>> get _requireBox {
    final box = _box;
    if (box == null || !box.isOpen) {
      throw StateError('HiveProductLocalSource has not been initialized.');
    }
    return box;
  }

  @override
  Future<List<ProductModel>> getAllVisible() async {
    final items = _requireBox.values
        .map(ProductModel.fromMap)
        .where((p) => p.syncStatus != SyncStatus.pendingDelete)
        .toList();

    items.sort((a, b) {
      final aDate = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bDate = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
      final cmp = bDate.compareTo(aDate);
      return cmp != 0 ? cmp : b.id.compareTo(a.id);
    });

    return items;
  }

  @override
  Future<List<ProductModel>> getAllRaw() async {
    return _requireBox.values.map(ProductModel.fromMap).toList();
  }

  @override
  Future<List<ProductModel>> getPending() async {
    return _requireBox.values
        .map(ProductModel.fromMap)
        .where((p) => p.syncStatus != SyncStatus.synced)
        .toList();
  }

  @override
  Future<ProductModel?> getById(int id) async {
    final raw = _requireBox.get(id.toString());
    return raw == null ? null : ProductModel.fromMap(raw);
  }

  @override
  Future<void> upsert(ProductModel product) async {
    await _requireBox.put(product.id.toString(), product.toMap());
  }

  @override
  Future<void> upsertAll(List<ProductModel> products) async {
    final entries = <String, Map<String, dynamic>>{
      for (final p in products) p.id.toString(): p.toMap(),
    };
    await _requireBox.putAll(entries);
  }

  @override
  Future<void> deleteById(int id) async {
    await _requireBox.delete(id.toString());
  }

  @override
  Future<void> clearAll() async {
    await _requireBox.clear();
  }
}

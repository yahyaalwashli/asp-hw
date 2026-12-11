import 'package:drift/drift.dart';

import '../../../models/product_model.dart';
import '../product_local_source.dart';
import 'app_database.dart';

class DriftProductLocalSource implements ProductLocalSource {
  late final AppDatabase _db;
  bool _initialized = false;

  DriftProductLocalSource([AppDatabase? database]) {
    if (database != null) {
      _db = database;
      _initialized = true;
    }
  }

  @override
  String get engineName => 'Drift (SQLite)';

  @override
  Future<void> init() async {
    if (!_initialized) {
      _db = AppDatabase();
      _initialized = true;
    }
  }

  @override
  Future<List<ProductModel>> getAllVisible() async {
    final rows = await (_db.select(_db.localProducts)
          ..where((t) => t.syncStatus.isNotValue(SyncStatus.pendingDelete.name))
          ..orderBy([
            (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
            (t) => OrderingTerm(expression: t.id, mode: OrderingMode.desc),
          ]))
        .get();

    return rows.map(_toModel).toList();
  }

  @override
  Future<List<ProductModel>> getAllRaw() async {
    final rows = await _db.select(_db.localProducts).get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<List<ProductModel>> getPending() async {
    final rows = await (_db.select(_db.localProducts)
          ..where((t) => t.syncStatus.isNotValue(SyncStatus.synced.name)))
        .get();
    return rows.map(_toModel).toList();
  }

  @override
  Future<ProductModel?> getById(int id) async {
    final row = await (_db.select(_db.localProducts)
          ..where((t) => t.id.equals(id)))
        .getSingleOrNull();
    return row == null ? null : _toModel(row);
  }

  @override
  Future<void> upsert(ProductModel product) async {
    await _db
        .into(_db.localProducts)
        .insertOnConflictUpdate(_toCompanion(product));
  }

  @override
  Future<void> upsertAll(List<ProductModel> products) async {
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(
        _db.localProducts,
        products.map(_toCompanion).toList(),
      );
    });
  }

  @override
  Future<void> deleteById(int id) async {
    await (_db.delete(_db.localProducts)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<void> clearAll() async {
    await _db.delete(_db.localProducts).go();
  }

  ProductModel _toModel(LocalProduct row) {
    return ProductModel(
      id: row.id,
      name: row.name,
      description: row.description,
      price: row.price,
      quantity: row.quantity,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      syncStatus: SyncStatus.fromName(row.syncStatus),
    );
  }

  LocalProductsCompanion _toCompanion(ProductModel product) {
    return LocalProductsCompanion(
      id: Value(product.id),
      name: Value(product.name),
      description: Value(product.description),
      price: Value(product.price),
      quantity: Value(product.quantity),
      createdAt: Value(product.createdAt),
      updatedAt: Value(product.updatedAt),
      syncStatus: Value(product.syncStatus.name),
    );
  }
}

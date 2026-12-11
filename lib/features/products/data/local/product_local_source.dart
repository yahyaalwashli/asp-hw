import '../../models/product_model.dart';

abstract class ProductLocalSource {
  String get engineName;

  Future<void> init();

  Future<List<ProductModel>> getAllVisible();

  Future<List<ProductModel>> getAllRaw();

  Future<List<ProductModel>> getPending();

  Future<ProductModel?> getById(int id);

  Future<void> upsert(ProductModel product);

  Future<void> upsertAll(List<ProductModel> products);

  Future<void> deleteById(int id);

  Future<void> clearAll();
}

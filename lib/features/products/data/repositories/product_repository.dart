import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';

class ProductRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Product>> getAllProducts() => _db.select(_db.products).get();

  Future<Product?> getProductById(int id) =>
      (_db.select(_db.products)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return getAllProducts();
    final q = query.toLowerCase();
    final all = await getAllProducts();
    return all.where((p) {
      return p.designation.toLowerCase().contains(q) ||
          p.ref.toLowerCase().contains(q) ||
          (p.brand.toLowerCase().contains(q));
    }).toList();
  }

  Future<List<Product>> getProductsByCategory(int categoryId) =>
      (_db.select(_db.products)
            ..where((p) => p.categoryId.equals(categoryId)))
          .get();

  Future<int> insertProduct(ProductsCompanion product) =>
      _db.into(_db.products).insert(product);

  Future<bool> updateProduct(Product product) async {
    await _db.update(_db.products).replace(product);
    return true;
  }

  Future<int> deleteProduct(int id) =>
      (_db.delete(_db.products)..where((p) => p.id.equals(id))).go();

  Future<String> generateProductRef() async {
    final all = await getAllProducts();
    return 'REF${(all.length + 1).toString().padLeft(5, '0')}';
  }

  Future<List<Category>> getCategories() => _db.select(_db.categories).get();
}

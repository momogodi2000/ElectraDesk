import 'package:drift/drift.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';

class ProductRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Product>> getAllProducts() => _db.select(_db.products).get();

  Future<Product?> getProductById(int id) =>
      (_db.select(_db.products)..where((p) => p.id.equals(id))).getSingleOrNull();

  /// SQL-based search - no full table load. Use for POS and large catalogs.
  Future<List<Product>> searchProductsSql(String query, {int limit = 100}) async {
    if (query.trim().isEmpty) {
      return (_db.select(_db.products)
            ..where((p) => p.status.equals('actif'))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
            ..limit(limit))
          .get();
    }
    final escaped = query.trim().replaceAll('%', '\\%').replaceAll('_', '\\_');
    final q = '%$escaped%';
    return (_db.select(_db.products)
          ..where((p) =>
              p.status.equals('actif') &
              (p.designation.like(q) | p.ref.like(q) | p.brand.like(q)))
          ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
          ..limit(limit))
        .get();
  }

  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return getAllProducts();
    return searchProductsSql(query, limit: 500);
  }

  /// Paginated products for catalog (e.g. 50 per page).
  Future<List<Product>> getProductsPage(int offset, int limit) =>
      (_db.select(_db.products)
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAt)])
            ..limit(limit, offset: offset))
          .get();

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

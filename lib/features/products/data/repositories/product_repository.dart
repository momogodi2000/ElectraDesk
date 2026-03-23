import 'package:drift/drift.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';

class ProductRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Product>> getAllProducts() => _db.select(_db.products).get();

  Future<Product?> getProductByScanCode(String code) =>
      (_db.select(_db.products)
            ..where((p) => p.barcode.equals(code) | p.qrCode.equals(code)))
          .getSingleOrNull();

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
              (p.designation.like(q) |
                  p.ref.like(q) |
                  p.brand.like(q) |
                  p.barcode.like(q) |
                  p.qrCode.like(q)))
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

  Future<String> generateUniqueBarcode() async {
    while (true) {
      final base12 = DateTime.now().millisecondsSinceEpoch
          .toString()
          .padLeft(12, '0')
          .substring(1, 13);
      final ean13 = _toEan13(base12);
      final existing = await (_db.select(_db.products)
            ..where((p) => p.barcode.equals(ean13)))
          .getSingleOrNull();
      if (existing == null) return ean13;
    }
  }

  Future<String> generateQrCodePayload({required String ref}) async {
    final code = await generateUniqueBarcode();
    return 'PRODUCT:$ref|BARCODE:$code';
  }

  String _toEan13(String base12) {
    var sum = 0;
    for (var i = 0; i < 12; i++) {
      final digit = int.parse(base12[i]);
      sum += (i % 2 == 0) ? digit : digit * 3;
    }
    final checksum = (10 - (sum % 10)) % 10;
    return '$base12$checksum';
  }

  Future<List<Category>> getCategories() => _db.select(_db.categories).get();
}

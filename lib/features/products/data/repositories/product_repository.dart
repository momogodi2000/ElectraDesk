import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class ProductRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Product>> getAllProducts() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.products).get();
    try {
      final items = await client.getItems('/api/v1/products');
      return items.map(Product.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<Product?> getProductByScanCode(String code) async {
    final list = await getAllProducts();
    for (final p in list) {
      if (p.barcode == code || p.qrCode == code) return p;
    }
    return null;
  }

  Future<Product?> getProductById(int id) async {
    final list = await getAllProducts();
    for (final p in list) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<List<Product>> searchProductsSql(String query, {int limit = 100}) async {
    final all = await getAllProducts();
    if (query.trim().isEmpty) {
      return all.where((p) => p.status == 'actif').take(limit).toList();
    }
    final q = query.trim().toLowerCase();
    final filtered = all.where((p) {
      return p.status == 'actif' &&
          (p.designation.toLowerCase().contains(q) ||
              p.ref.toLowerCase().contains(q) ||
              p.brand.toLowerCase().contains(q) ||
              (p.barcode?.toLowerCase().contains(q) ?? false) ||
              (p.qrCode?.toLowerCase().contains(q) ?? false));
    }).toList();
    return filtered.take(limit).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    if (query.isEmpty) return getAllProducts();
    return searchProductsSql(query, limit: 500);
  }

  Future<List<Product>> getProductsPage(int offset, int limit) async {
    final all = await getAllProducts();
    all.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (offset >= all.length) return <Product>[];
    final end = (offset + limit > all.length) ? all.length : offset + limit;
    return all.sublist(offset, end);
  }

  Future<List<Product>> getProductsByCategory(int categoryId) async {
    final all = await getAllProducts();
    return all.where((p) => p.categoryId == categoryId).toList();
  }

  Future<int> insertProduct(ProductsCompanion product) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.products).insert(product);
    try {
      final id = await client.postObject('/api/v1/products', {
        'ref': product.ref.value,
        'barcode': product.barcode.present ? product.barcode.value : null,
        'qrCode': product.qrCode.present ? product.qrCode.value : null,
        'categoryId': product.categoryId.present ? product.categoryId.value : null,
        'designation': product.designation.value,
        'brand': product.brand.value,
        'model': product.model.value,
        'color': product.color.present ? product.color.value : null,
        'specs': product.specs.present ? product.specs.value : null,
        'purchasePriceHt': product.purchasePriceHt.value,
        'salePriceTtc': product.salePriceTtc.value,
        'marginPct': product.marginPct.value,
        'qtyStock': product.qtyStock.value,
        'thresholdAlert': product.thresholdAlert.value,
        'supplierIds': product.supplierIds.present ? product.supplierIds.value : null,
        'entryDate': product.entryDate.value.toIso8601String(),
        'status': product.status.value,
        'createdAt': product.createdAt.value.toIso8601String(),
        'updatedAt': product.updatedAt.value.toIso8601String(),
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<bool> updateProduct(Product product) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.products).replace(product);
      return true;
    }
    try {
      return client.putObject('/api/v1/products/${product.id}', product.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<int> deleteProduct(int id) async {
    final client = await _net.client();
    if (client == null) {
      return (_db.delete(_db.products)..where((p) => p.id.equals(id))).go();
    }
    try {
      final ok = await client.deleteObject('/api/v1/products/$id');
      return ok ? 1 : 0;
    } finally {
      client.dispose();
    }
  }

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
      final existing = await getProductByScanCode(ean13);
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

  Future<List<Category>> getCategories() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.categories).get();
    try {
      final items = await client.getItems('/api/v1/categories');
      return items.map(Category.fromJson).toList();
    } finally {
      client.dispose();
    }
  }
}

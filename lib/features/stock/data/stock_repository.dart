import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class StockRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Product>> getProductsWithStock() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.products).get();
    try {
      final items = await client.getItems('/api/v1/stock/products');
      return items.map(Product.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<List<StockMovement>> getMovements({int? productId, int limit = 500}) async {
    final client = await _net.client();
    if (client == null) {
      var q = _db.select(_db.stockMovements)
        ..orderBy([(t) => OrderingTerm.desc(t.createdAt)])
        ..limit(limit);
      if (productId != null) q = q..where((m) => m.productId.equals(productId));
      return q.get();
    }
    try {
      final query = <String, String>{'limit': '$limit'};
      if (productId != null) query['productId'] = '$productId';
      final items = await client.getItems('/api/v1/stock/movements', query: query);
      return items.map(StockMovement.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<void> addStockEntry({
    required int productId,
    required int qty,
    required String reason,
    required int userId,
  }) async {
    final client = await _net.client();
    if (client == null) {
      final product =
          await (_db.select(_db.products)..where((p) => p.id.equals(productId))).getSingle();
      final newQty = product.qtyStock + qty;
      await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
          .write(ProductsCompanion(qtyStock: Value(newQty)));
      await _db.into(_db.stockMovements).insert(
            StockMovementsCompanion.insert(
              productId: productId,
              type: 'entree',
              qty: qty,
              reason: Value(reason),
              userId: userId,
              createdAt: DateTime.now(),
            ),
          );
      return;
    }
    try {
      await client.postObject('/api/v1/stock/add-entry', {
        'productId': productId,
        'qty': qty,
        'reason': reason,
        'userId': userId,
      });
    } finally {
      client.dispose();
    }
  }

  Future<void> recordInventory({
    required int productId,
    required int countedQty,
    required int userId,
  }) async {
    final client = await _net.client();
    if (client == null) {
      final product =
          await (_db.select(_db.products)..where((p) => p.id.equals(productId))).getSingle();
      final diff = countedQty - product.qtyStock;
      await _db.into(_db.inventoryCounts).insert(
            InventoryCountsCompanion.insert(
              productId: productId,
              countedQty: countedQty,
              systemQty: product.qtyStock,
              diff: diff,
              date: DateTime.now(),
              userId: userId,
            ),
          );
      if (diff != 0) {
        await (_db.update(_db.products)..where((p) => p.id.equals(productId)))
            .write(ProductsCompanion(qtyStock: Value(countedQty)));
        await _db.into(_db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: productId,
                type: diff > 0 ? 'entree' : 'sortie',
                qty: diff.abs(),
                reason: const Value('Inventaire'),
                userId: userId,
                createdAt: DateTime.now(),
              ),
            );
      }
      return;
    }
    try {
      await client.postObject('/api/v1/stock/inventory', {
        'productId': productId,
        'countedQty': countedQty,
        'userId': userId,
      });
    } finally {
      client.dispose();
    }
  }
}

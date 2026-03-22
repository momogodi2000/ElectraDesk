import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class PurchaseOrderRepository {
  final _db = getIt<AppDatabase>();

  Future<List<PurchaseOrder>> getAllOrders() =>
      _db.select(_db.purchaseOrders).get();

  Future<List<PurchaseOrderItem>> getOrderItems(int orderId) =>
      (_db.select(_db.purchaseOrderItems)
            ..where((i) => i.orderId.equals(orderId)))
          .get();

  Future<PurchaseOrder?> getOrderById(int id) =>
      (_db.select(_db.purchaseOrders)..where((o) => o.id.equals(id)))
          .getSingleOrNull();

  Future<int> insertOrder(PurchaseOrdersCompanion order) =>
      _db.into(_db.purchaseOrders).insert(order);

  Future<void> insertOrderItem(PurchaseOrderItemsCompanion item) =>
      _db.into(_db.purchaseOrderItems).insert(item);

  Future<void> updateOrder(PurchaseOrder o) =>
      _db.update(_db.purchaseOrders).replace(o);

  Future<void> updateOrderItem(PurchaseOrderItem i) =>
      _db.update(_db.purchaseOrderItems).replace(i);

  Future<void> deleteOrder(int id) async {
    await (_db.delete(_db.purchaseOrderItems)..where((i) => i.orderId.equals(id))).go();
    await (_db.delete(_db.purchaseOrders)..where((o) => o.id.equals(id))).go();
  }
}

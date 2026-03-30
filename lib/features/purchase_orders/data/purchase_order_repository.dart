import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class PurchaseOrderRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<PurchaseOrder>> getAllOrders() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.purchaseOrders).get();
    try {
      final items = await client.getItems('/api/v1/purchase-orders');
      return items.map(PurchaseOrder.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<List<PurchaseOrderItem>> getOrderItems(int orderId) async {
    final client = await _net.client();
    if (client == null) {
      return (_db.select(_db.purchaseOrderItems)..where((i) => i.orderId.equals(orderId))).get();
    }
    try {
      final items = await client.getItems('/api/v1/purchase-orders/$orderId/items');
      return items.map(PurchaseOrderItem.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<PurchaseOrder?> getOrderById(int id) async {
    final list = await getAllOrders();
    for (final o in list) {
      if (o.id == id) return o;
    }
    return null;
  }

  Future<int> insertOrder(PurchaseOrdersCompanion order) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.purchaseOrders).insert(order);
    try {
      final id = await client.postObject('/api/v1/purchase-orders', {
        'supplierId': order.supplierId.value,
        'status': order.status.value,
        'createdAt': order.createdAt.value.toIso8601String(),
        'receivedAt': order.receivedAt.present && order.receivedAt.value != null
            ? order.receivedAt.value!.toIso8601String()
            : null,
        'userId': order.userId.value,
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<void> insertOrderItem(PurchaseOrderItemsCompanion item) async {
    final client = await _net.client();
    if (client == null) {
      await _db.into(_db.purchaseOrderItems).insert(item);
      return;
    }
    try {
      await client.postObject('/api/v1/purchase-orders/${item.orderId.value}/items', {
        'productId': item.productId.value,
        'qtyOrdered': item.qtyOrdered.value,
        'qtyReceived': item.qtyReceived.present ? item.qtyReceived.value : 0,
        'unitPriceHt': item.unitPriceHt.value,
      });
    } finally {
      client.dispose();
    }
  }

  Future<void> updateOrder(PurchaseOrder o) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.purchaseOrders).replace(o);
      return;
    }
    try {
      await client.putObject('/api/v1/purchase-orders/${o.id}', o.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<void> updateOrderItem(PurchaseOrderItem i) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.purchaseOrderItems).replace(i);
      return;
    }
    try {
      await client.putObject('/api/v1/purchase-order-items/${i.id}', i.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<void> deleteOrder(int id) async {
    final client = await _net.client();
    if (client == null) {
      await (_db.delete(_db.purchaseOrderItems)..where((i) => i.orderId.equals(id))).go();
      await (_db.delete(_db.purchaseOrders)..where((o) => o.id.equals(id))).go();
      return;
    }
    try {
      await client.deleteObject('/api/v1/purchase-orders/$id');
    } finally {
      client.dispose();
    }
  }
}

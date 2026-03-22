import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/purchase_orders/data/purchase_order_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late PurchaseOrderRepository repo;
  int userId = 0;
  int supplierId = 0;
  int productId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = PurchaseOrderRepository();

    final now = DateTime.now();
    final empId = await db.into(db.employees).insert(
          EmployeesCompanion.insert(
            name: 'Test',
            position: 'Admin',
            hireDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    final id = await db.into(db.users).insert(
          UsersCompanion.insert(
            employeeId: empId,
            login: 'test',
            passwordHash: 'hash',
            role: 'ADMIN',
            createdAt: now,
            updatedAt: now,
          ),
        );
    userId = id;

    await db.into(db.categories).insert(
          CategoriesCompanion.insert(name: 'Test'),
        );
    final sid = await db.into(db.suppliers).insert(
          SuppliersCompanion.insert(
            name: 'Supplier A',
            createdAt: now,
            updatedAt: now,
          ),
        );
    supplierId = sid;

    final pid = await db.into(db.products).insert(
          ProductsCompanion.insert(
            ref: 'REF001',
            designation: 'Product',
            brand: 'B',
            model: 'M',
            purchasePriceHt: 100,
            salePriceTtc: 150,
            marginPct: 50,
            qtyStock: 0,
            thresholdAlert: 5,
            entryDate: now,
            status: 'actif',
            createdAt: now,
            updatedAt: now,
          ),
        );
    productId = pid;
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('PurchaseOrderRepository', () {
    test('getAllOrders returns empty initially', () async {
      final list = await repo.getAllOrders();
      expect(list, isEmpty);
    });

    test('insertOrder and getAllOrders', () async {
      final now = DateTime.now();
      final orderId = await repo.insertOrder(PurchaseOrdersCompanion.insert(
        supplierId: supplierId,
        status: 'draft',
        createdAt: now,
        userId: userId,
      ));
      final list = await repo.getAllOrders();
      expect(list.length, 1);
      expect(list.first.id, orderId);
      expect(list.first.status, 'draft');
    });

    test('getOrderById returns order', () async {
      final now = DateTime.now();
      final orderId = await repo.insertOrder(PurchaseOrdersCompanion.insert(
        supplierId: supplierId,
        status: 'draft',
        createdAt: now,
        userId: userId,
      ));
      final order = await repo.getOrderById(orderId);
      expect(order, isNotNull);
      expect(order!.id, orderId);
      expect(order.supplierId, supplierId);
    });

    test('insertOrderItem and getOrderItems', () async {
      final now = DateTime.now();
      final orderId = await repo.insertOrder(PurchaseOrdersCompanion.insert(
        supplierId: supplierId,
        status: 'draft',
        createdAt: now,
        userId: userId,
      ));
      await repo.insertOrderItem(PurchaseOrderItemsCompanion.insert(
        orderId: orderId,
        productId: productId,
        qtyOrdered: 10,
        unitPriceHt: 50,
      ));
      final items = await repo.getOrderItems(orderId);
      expect(items.length, 1);
      expect(items.first.productId, productId);
      expect(items.first.qtyOrdered, 10);
      expect(items.first.qtyReceived, 0);
    });

    test('updateOrder and updateOrderItem', () async {
      final now = DateTime.now();
      final orderId = await repo.insertOrder(PurchaseOrdersCompanion.insert(
        supplierId: supplierId,
        status: 'draft',
        createdAt: now,
        userId: userId,
      ));
      await repo.insertOrderItem(PurchaseOrderItemsCompanion.insert(
        orderId: orderId,
        productId: productId,
        qtyOrdered: 5,
        unitPriceHt: 100,
      ));
      final order = (await repo.getOrderById(orderId))!;
      final item = (await repo.getOrderItems(orderId)).first;
      await repo.updateOrder(order.copyWith(status: 'sent'));
      await repo.updateOrderItem(item.copyWith(qtyReceived: 3));
      final updatedOrder = await repo.getOrderById(orderId);
      final updatedItems = await repo.getOrderItems(orderId);
      expect(updatedOrder!.status, 'sent');
      expect(updatedItems.first.qtyReceived, 3);
    });

    test('deleteOrder removes order and items', () async {
      final now = DateTime.now();
      final orderId = await repo.insertOrder(PurchaseOrdersCompanion.insert(
        supplierId: supplierId,
        status: 'draft',
        createdAt: now,
        userId: userId,
      ));
      await repo.insertOrderItem(PurchaseOrderItemsCompanion.insert(
        orderId: orderId,
        productId: productId,
        qtyOrdered: 5,
        unitPriceHt: 100,
      ));
      await repo.deleteOrder(orderId);
      final order = await repo.getOrderById(orderId);
      expect(order, isNull);
      final list = await repo.getAllOrders();
      expect(list, isEmpty);
    });
  });
}

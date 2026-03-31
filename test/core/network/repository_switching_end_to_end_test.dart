import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';
import 'package:electradesk/features/dashboard/data/dashboard_repository.dart';
import 'package:electradesk/features/expenses/data/expense_repository.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import 'package:electradesk/features/purchase_orders/data/purchase_order_repository.dart';
import 'package:electradesk/features/stock/data/stock_repository.dart';
import 'package:electradesk/features/suppliers/data/supplier_repository.dart';
import 'package:electradesk/features/warehouses/data/warehouse_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  group('Repository switching end-to-end', () {
    test('CLIENT repositories read/write through MASTER LAN API', () async {
      final masterDb = await createTestDatabase();
      final clientDb = await createTestDatabase();
      addTearDown(masterDb.close);

      final server = LanServerService(masterDb);
      await server.start(
        bindHost: '127.0.0.1',
        bindPort: 0,
        sharedToken: 'switch-e2e-token',
      );
      addTearDown(server.stop);

      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(key: 'network_mode', value: 'CLIENT'),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(key: 'master_ip', value: '127.0.0.1'),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'master_port',
              value: '${server.port!}',
            ),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'shared_token',
              value: 'switch-e2e-token',
            ),
          );

      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      getIt.registerSingleton<AppDatabase>(
        clientDb,
        dispose: (db) => db.close(),
      );
      getIt.registerSingleton<NetworkConfigRepository>(
        NetworkConfigRepository(clientDb),
      );

      final supplierRepo = SupplierRepository();
      final productRepo = ProductRepository();
      final warehouseRepo = WarehouseRepository();
      final purchaseRepo = PurchaseOrderRepository();
      final stockRepo = StockRepository();
      final expenseRepo = ExpenseRepository();
      final promotionRepo = PromotionRepository();
      final accountingRepo = AccountingRepository();
      final dashboardRepo = DashboardRepository();

      final now = DateTime.now();

      final supplierId = await supplierRepo.insertSupplier(
        SuppliersCompanion.insert(
          name: 'Remote Supplier',
          phone: const Value('677000111'),
          email: const Value('supplier@remote.test'),
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(supplierId, greaterThan(0));

      final productId = await productRepo.insertProduct(
        ProductsCompanion.insert(
          ref: 'REF-REMOTE-001',
          designation: 'Remote Product',
          brand: 'Electra',
          model: 'R1',
          purchasePriceHt: 1000,
          salePriceTtc: 1500,
          marginPct: 50,
          qtyStock: 5,
          thresholdAlert: 3,
          entryDate: now,
          status: 'actif',
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(productId, greaterThan(0));

      await stockRepo.addStockEntry(
        productId: productId,
        qty: 7,
        reason: 'Initial remote stock sync',
        userId: 1,
      );

      final warehouseId = await warehouseRepo.insertWarehouse(
        WarehousesCompanion.insert(
          name: 'Remote Warehouse',
          address: const Value('LAN street'),
          isDefault: const Value(0),
        ),
      );
      expect(warehouseId, greaterThan(0));

      final orderId = await purchaseRepo.insertOrder(
        PurchaseOrdersCompanion.insert(
          supplierId: supplierId,
          status: 'draft',
          createdAt: now,
          userId: 1,
        ),
      );
      expect(orderId, greaterThan(0));

      await purchaseRepo.insertOrderItem(
        PurchaseOrderItemsCompanion.insert(
          orderId: orderId,
          productId: productId,
          qtyOrdered: 2,
          unitPriceHt: 900,
          qtyReceived: const Value(0),
        ),
      );

      final expenseId = await expenseRepo.insertExpense(
        ExpensesCompanion.insert(
          category: 'transport',
          amount: 2500,
          date: now,
          userId: 1,
          createdAt: now,
          reason: const Value('Fuel'),
        ),
      );
      expect(expenseId, greaterThan(0));

      final promoId = await promotionRepo.insertPromotion(
        PromotionsCompanion.insert(
          code: 'LANPROMO',
          type: 'pct',
          value: 10,
          startDate: now.subtract(const Duration(days: 1)),
          endDate: now.add(const Duration(days: 7)),
          active: const Value(1),
          createdAt: now,
        ),
      );
      expect(promoId, greaterThan(0));

      final saleUserId = await _ensureMasterUser(masterDb);
      await masterDb
          .into(masterDb.sales)
          .insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-LAN-001',
              userId: saleUserId,
              totalTtc: 1500,
              totalHt: 1250,
              tvaAmount: 250,
              paymentMode: 'cash',
              status: 'payee',
              createdAt: now,
            ),
          );

      final sessionId = await masterDb
          .into(masterDb.cashSessions)
          .insert(
            CashSessionsCompanion.insert(
              openedAt: now,
              openingBalance: 5000,
              userId: saleUserId,
              status: 'open',
            ),
          );
      await masterDb
          .into(masterDb.cashMovements)
          .insert(
            CashMovementsCompanion.insert(
              sessionId: sessionId,
              type: 'in',
              amount: 1500,
              reason: const Value('Remote sale'),
              createdAt: now,
            ),
          );

      final suppliers = await supplierRepo.getAllSuppliers();
      final products = await productRepo.getAllProducts();
      final warehouses = await warehouseRepo.getAllWarehouses();
      final orderItems = await purchaseRepo.getOrderItems(orderId);
      final expenses = await expenseRepo.getAllExpenses();
      final promo = await promotionRepo.getByCode('LANPROMO');
      final sales = await accountingRepo.getSalesInRange(
        now.subtract(const Duration(days: 1)),
        now.add(const Duration(days: 1)),
      );

      expect(suppliers.any((s) => s.id == supplierId), isTrue);
      expect(products.any((p) => p.id == productId), isTrue);
      expect(warehouses.any((w) => w.id == warehouseId), isTrue);
      expect(orderItems.length, 1);
      expect(expenses.any((e) => e.id == expenseId), isTrue);
      expect(promo?.id, promoId);
      expect(sales.any((s) => s.invoiceNumber == 'INV-LAN-001'), isTrue);

      final totalSales = await accountingRepo.getTotalSalesInRange(
        now.subtract(const Duration(days: 1)),
        now.add(const Duration(days: 1)),
      );
      expect(totalSales, 1500);

      expect(await dashboardRepo.getTodaySales(), 1500);
      expect(await dashboardRepo.getTodaySalesCount(), 1);
      expect(await dashboardRepo.hasOpenCashSession(), isTrue);
      expect(await dashboardRepo.getOpenCashBalance(), 6500);

      final masterProduct = await (masterDb.select(
        masterDb.products,
      )..where((p) => p.id.equals(productId))).getSingle();
      expect(masterProduct.qtyStock, 12);

      final localProducts = await clientDb.select(clientDb.products).get();
      expect(localProducts, isEmpty);

      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
    });
  });
}

Future<int> _ensureMasterUser(AppDatabase db) async {
  final now = DateTime.now();
  final employeeId = await db
      .into(db.employees)
      .insert(
        EmployeesCompanion.insert(
          name: 'LAN Admin',
          position: 'Owner',
          hireDate: now,
          createdAt: now,
          updatedAt: now,
        ),
      );
  return db
      .into(db.users)
      .insert(
        UsersCompanion.insert(
          employeeId: employeeId,
          login: 'lan_admin',
          passwordHash: 'hash',
          role: 'ADMIN',
          createdAt: now,
          updatedAt: now,
        ),
      );
}

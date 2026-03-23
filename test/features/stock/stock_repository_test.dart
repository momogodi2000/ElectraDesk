import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/stock/data/stock_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late StockRepository repo;
  int userId = 0;
  int productId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = StockRepository();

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
    userId = await db.into(db.users).insert(
          UsersCompanion.insert(
            employeeId: empId,
            login: 'test',
            passwordHash: 'hash',
            role: 'ADMIN',
            createdAt: now,
            updatedAt: now,
          ),
        );
    productId = await db.into(db.products).insert(
          ProductsCompanion.insert(
            ref: 'REF00001',
            designation: 'Prod',
            brand: 'B',
            model: 'M',
            purchasePriceHt: 1000,
            salePriceTtc: 1500,
            marginPct: 33,
            qtyStock: 10,
            thresholdAlert: 5,
            entryDate: now,
            status: 'actif',
            createdAt: now,
            updatedAt: now,
          ),
        );
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('StockRepository', () {
    test('getProductsWithStock returns products', () async {
      final list = await repo.getProductsWithStock();
      expect(list.length, 1);
      expect(list.first.qtyStock, 10);
    });

    test('getMovements returns empty initially', () async {
      final list = await repo.getMovements();
      expect(list, isEmpty);
    });

    test('getMovements with productId filters', () async {
      final list = await repo.getMovements(productId: productId);
      expect(list, isEmpty);
    });

    test('addStockEntry increases qty and creates movement', () async {
      await repo.addStockEntry(
        productId: productId,
        qty: 5,
        reason: 'Réception',
        userId: userId,
      );
      final products = await repo.getProductsWithStock();
      expect(products.first.qtyStock, 15);
      final movements = await repo.getMovements(productId: productId);
      expect(movements.length, 1);
      expect(movements.first.type, 'entree');
      expect(movements.first.qty, 5);
    });

    test('recordInventory with same qty does not create stock movement', () async {
      await repo.recordInventory(
        productId: productId,
        countedQty: 10,
        userId: userId,
      );
      final movements = await repo.getMovements(productId: productId);
      expect(movements, isEmpty);
    });

    test('recordInventory with diff updates stock and creates movement', () async {
      await repo.recordInventory(
        productId: productId,
        countedQty: 25,
        userId: userId,
      );
      final products = await repo.getProductsWithStock();
      expect(products.first.qtyStock, 25);
      final movements = await repo.getMovements(productId: productId);
      expect(movements.length, 1);
      expect(movements.first.type, 'entree');
      expect(movements.first.qty, 15);
    });

    test('recordInventory with lower count creates sortie', () async {
      await repo.recordInventory(
        productId: productId,
        countedQty: 3,
        userId: userId,
      );
      final products = await repo.getProductsWithStock();
      expect(products.first.qtyStock, 3);
      final movements = await repo.getMovements(productId: productId);
      expect(movements.length, 1);
      expect(movements.first.type, 'sortie');
      expect(movements.first.qty, 7);
    });
  });
}

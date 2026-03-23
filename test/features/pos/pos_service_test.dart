import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PosService posService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    posService = PosService();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  Future<(int, int)> seedUserAndProduct() async {
    final now = DateTime.now();
    final empId = await db.into(db.employees).insert(
          EmployeesCompanion.insert(
            name: 'Cashier',
            position: 'CAISSIER',
            hireDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    final userId = await db.into(db.users).insert(
          UsersCompanion.insert(
            employeeId: empId,
            login: 'cashier',
            passwordHash: 'hash',
            role: 'CAISSIER',
            createdAt: now,
            updatedAt: now,
          ),
        );
    final productId = await db.into(db.products).insert(
          ProductsCompanion.insert(
            ref: 'REF-POS-001',
            designation: 'Phone',
            brand: 'Brand',
            model: 'M',
            purchasePriceHt: 1000,
            salePriceTtc: 1500,
            marginPct: 33,
            qtyStock: 20,
            thresholdAlert: 2,
            entryDate: now,
            status: 'actif',
            createdAt: now,
            updatedAt: now,
          ),
        );
    return (userId, productId);
  }

  group('PosService', () {
    test('validateSale returns error when items empty and user logged in', () async {
      final (userId, _) = await seedUserAndProduct();
      SharedPreferences.setMockInitialValues({'current_user_id': userId});

      final result = await posService.validateSale(items: [], paymentMode: 'especes');

      expect(result.success, false);
      expect(result.error, isNotNull);
    });

    test('validateSale returns error when user not logged in', () async {
      final result = await posService.validateSale(
        items: [
          PosCartItem(
            productId: 1,
            ref: 'REF001',
            designation: 'Test',
            unitPrice: 1000,
            qty: 1,
          ),
        ],
        paymentMode: 'especes',
      );
      expect(result.success, false);
      expect(result.error, contains('connecté'));
    });

    test('validateSale succeeds and updates stock and sale tables', () async {
      final (userId, productId) = await seedUserAndProduct();
      SharedPreferences.setMockInitialValues({'current_user_id': userId});

      final result = await posService.validateSale(
        items: [
          PosCartItem(
            productId: productId,
            ref: 'REF-POS-001',
            designation: 'Phone',
            unitPrice: 1500,
            qty: 2,
          ),
        ],
        paymentMode: 'especes',
      );

      expect(result.success, isTrue);
      expect(result.invoiceNumber, isNotNull);
      expect(result.saleId, isNotNull);

      final sales = await db.select(db.sales).get();
      final saleItems = await db.select(db.saleItems).get();
      expect(sales.length, 1);
      expect(saleItems.length, 1);
      expect(sales.first.totalTtc, 3000);

      final updatedProduct = await (db.select(db.products)
            ..where((p) => p.id.equals(productId)))
          .getSingle();
      expect(updatedProduct.qtyStock, 18);
    });

    test('validateSale applies fixed discount and loyalty discount floor', () async {
      final (userId, productId) = await seedUserAndProduct();
      SharedPreferences.setMockInitialValues({'current_user_id': userId});

      final result = await posService.validateSale(
        items: [
          PosCartItem(
            productId: productId,
            ref: 'REF-POS-001',
            designation: 'Phone',
            unitPrice: 1500,
            qty: 1,
          ),
        ],
        paymentMode: 'mtn_momo',
        discountType: 'fixed',
        discountValue: 1000,
        loyaltyDiscountAmount: 1000,
      );

      expect(result.success, isTrue);
      expect(result.totalTtc, 0);
    });
  });
}



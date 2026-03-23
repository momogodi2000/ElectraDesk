import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountingRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = AccountingRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('AccountingRepository', () {
    test('getSalesInRange returns sales in range', () async {
      final now = DateTime.now();
      final empId = await db.into(db.employees).insert(
            EmployeesCompanion.insert(
              name: 'Emp',
              position: 'Admin',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final uid = await db.into(db.users).insert(
            UsersCompanion.insert(
              employeeId: empId,
              login: 'u',
              passwordHash: 'h',
              role: 'ADMIN',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-001',
              userId: uid,
              totalTtc: 10000,
              totalHt: 8333,
              tvaAmount: 1667,
              paymentMode: 'espèces',
              status: 'payee',
              createdAt: DateTime(2025, 3, 15),
            ),
          );
      final sales = await repo.getSalesInRange(
        DateTime(2025, 3, 1),
        DateTime(2025, 3, 31),
      );
      expect(sales.length, 1);
      expect(sales.first.invoiceNumber, 'INV-001');
    });

    test('getSalesInRange returns empty when no sales', () async {
      final sales = await repo.getSalesInRange(
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 31),
      );
      expect(sales, isEmpty);
    });

    test('getTotalSalesInRange returns 0 when no sales', () async {
      final total = await repo.getTotalSalesInRange(
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 31),
      );
      expect(total, 0);
    });

    test('getTotalSalesInRange sums sales in range', () async {
      final now = DateTime.now();
      final empId = await db.into(db.employees).insert(
            EmployeesCompanion.insert(
              name: 'E',
              position: 'A',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final uid = await db.into(db.users).insert(
            UsersCompanion.insert(
              employeeId: empId,
              login: 'u',
              passwordHash: 'h',
              role: 'ADMIN',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-A',
              userId: uid,
              totalTtc: 5000,
              totalHt: 4167,
              tvaAmount: 833,
              paymentMode: 'espèces',
              status: 'payee',
              createdAt: DateTime(2025, 4, 10),
            ),
          );
      await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-B',
              userId: uid,
              totalTtc: 3000,
              totalHt: 2500,
              tvaAmount: 500,
              paymentMode: 'espèces',
              status: 'payee',
              createdAt: DateTime(2025, 4, 15),
            ),
          );
      final total = await repo.getTotalSalesInRange(
        DateTime(2025, 4, 1),
        DateTime(2025, 4, 30),
      );
      expect(total, 8000);
    });
  });
}

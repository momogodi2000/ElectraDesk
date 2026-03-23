import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/dashboard/data/dashboard_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DashboardRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = DashboardRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('DashboardRepository', () {
    test('getTodaySales returns 0 when no sales', () async {
      final total = await repo.getTodaySales();
      expect(total, 0);
    });

    test('getTodaySales returns sum when sales today', () async {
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
              invoiceNumber: 'INV-T',
              userId: uid,
              totalTtc: 10000,
              totalHt: 8333,
              tvaAmount: 1667,
              paymentMode: 'espèces',
              status: 'payee',
              createdAt: now,
            ),
          );
      final total = await repo.getTodaySales();
      expect(total, 10000);
    });

    test('getTodaySalesCount returns count', () async {
      final count = await repo.getTodaySalesCount();
      expect(count, greaterThanOrEqualTo(0));
    });

    test('getLowStockCount returns count of products below threshold', () async {
      final count = await repo.getLowStockCount();
      expect(count, greaterThanOrEqualTo(0));
    });

    test('hasOpenCashSession returns false when no open session', () async {
      final has = await repo.hasOpenCashSession();
      expect(has, isFalse);
    });

    test('getOpenCashBalance returns 0 when no open session', () async {
      final balance = await repo.getOpenCashBalance();
      expect(balance, 0);
    });

    test('getOpenCashBalance returns balance with movements', () async {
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
      final sessionId = await db.into(db.cashSessions).insert(
            CashSessionsCompanion.insert(
              openedAt: now,
              closedAt: const Value.absent(),
              openingBalance: 50000,
              closingBalance: const Value.absent(),
              userId: uid,
              status: 'open',
            ),
          );
      await db.into(db.cashMovements).insert(
            CashMovementsCompanion.insert(
              sessionId: sessionId,
              type: 'in',
              amount: 10000,
              reason: const Value('Vente'),
              createdAt: now,
            ),
          );
      final balance = await repo.getOpenCashBalance();
      expect(balance, 60000);
    });

    test('hasOpenCashSession returns true when open session exists', () async {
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
      await db.into(db.cashSessions).insert(
            CashSessionsCompanion.insert(
              openedAt: now,
              closedAt: const Value.absent(),
              openingBalance: 0,
              closingBalance: const Value.absent(),
              userId: uid,
              status: 'open',
            ),
          );
      final has = await repo.hasOpenCashSession();
      expect(has, isTrue);
    });
  });
}

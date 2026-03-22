import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/expenses/data/expense_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ExpenseRepository repo;
  int userId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = ExpenseRepository();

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
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('ExpenseRepository', () {
    test('getAllExpenses returns empty initially', () async {
      final list = await repo.getAllExpenses();
      expect(list, isEmpty);
    });

    test('insert and getAllExpenses', () async {
      final now = DateTime.now();
      await repo.insertExpense(ExpensesCompanion.insert(
        category: 'Loyer',
        amount: 150000,
        date: now,
        reason: Value('Mensualité mars'),
        userId: userId,
        createdAt: now,
      ));
      final list = await repo.getAllExpenses();
      expect(list.length, 1);
      expect(list.first.category, 'Loyer');
      expect(list.first.amount, 150000);
    });

    test('getExpensesInRange filters by date', () async {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month, 28);
      await repo.insertExpense(ExpensesCompanion.insert(
        category: 'In',
        amount: 1000,
        date: start.add(const Duration(days: 5)),
        userId: userId,
        createdAt: now,
      ));
      await repo.insertExpense(ExpensesCompanion.insert(
        category: 'Out',
        amount: 2000,
        date: start.subtract(const Duration(days: 10)),
        userId: userId,
        createdAt: now,
      ));
      final inRange = await repo.getExpensesInRange(start, end);
      expect(inRange.length, 1);
      expect(inRange.first.category, 'In');
    });

    test('getTotalInRange sums amounts', () async {
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month, 28);
      await repo.insertExpense(ExpensesCompanion.insert(
        category: 'A',
        amount: 1000,
        date: start.add(const Duration(days: 1)),
        userId: userId,
        createdAt: now,
      ));
      await repo.insertExpense(ExpensesCompanion.insert(
        category: 'B',
        amount: 2500,
        date: start.add(const Duration(days: 2)),
        userId: userId,
        createdAt: now,
      ));
      final total = await repo.getTotalInRange(start, end);
      expect(total, 3500);
    });

    test('updateExpense and deleteExpense', () async {
      final now = DateTime.now();
      final id = await repo.insertExpense(ExpensesCompanion.insert(
        category: 'Old',
        amount: 100,
        date: now,
        userId: userId,
        createdAt: now,
      ));
      final list = await repo.getAllExpenses();
      final exp = list.first;
      await repo.updateExpense(exp.copyWith(category: 'Updated', amount: 200));
      final updated = await repo.getAllExpenses();
      expect(updated.first.category, 'Updated');
      expect(updated.first.amount, 200);
      await repo.deleteExpense(id);
      final afterDelete = await repo.getAllExpenses();
      expect(afterDelete, isEmpty);
    });
  });
}

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class ExpenseRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Expense>> getAllExpenses() =>
      _db.select(_db.expenses).get();

  Future<List<Expense>> getExpensesInRange(DateTime start, DateTime end) async {
    final all = await _db.select(_db.expenses).get();
    return all.where((e) {
      return !e.date.isBefore(start) && !e.date.isAfter(end);
    }).toList();
  }

  Future<double> getTotalInRange(DateTime start, DateTime end) async {
    final list = await getExpensesInRange(start, end);
    return list.fold<double>(0, (sum, e) => sum + e.amount);
  }

  Future<int> insertExpense(ExpensesCompanion exp) =>
      _db.into(_db.expenses).insert(exp);

  Future<void> updateExpense(Expense e) =>
      _db.update(_db.expenses).replace(e);

  Future<void> deleteExpense(int id) =>
      (_db.delete(_db.expenses)..where((x) => x.id.equals(id))).go();
}

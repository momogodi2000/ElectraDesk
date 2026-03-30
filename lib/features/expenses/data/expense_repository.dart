import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class ExpenseRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Expense>> getAllExpenses() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.expenses).get();
    try {
      final items = await client.getItems('/api/v1/expenses');
      return items.map(Expense.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<List<Expense>> getExpensesInRange(DateTime start, DateTime end) async {
    final all = await getAllExpenses();
    return all.where((e) => !e.date.isBefore(start) && !e.date.isAfter(end)).toList();
  }

  Future<double> getTotalInRange(DateTime start, DateTime end) async {
    final list = await getExpensesInRange(start, end);
    return list.fold<double>(0, (sum, e) => sum + e.amount);
  }

  Future<int> insertExpense(ExpensesCompanion exp) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.expenses).insert(exp);
    try {
      final id = await client.postObject('/api/v1/expenses', {
        'category': exp.category.value,
        'amount': exp.amount.value,
        'date': exp.date.value.toIso8601String(),
        'reason': exp.reason.present ? exp.reason.value : null,
        'userId': exp.userId.value,
        'createdAt': exp.createdAt.value.toIso8601String(),
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<void> updateExpense(Expense e) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.expenses).replace(e);
      return;
    }
    try {
      await client.putObject('/api/v1/expenses/${e.id}', e.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<void> deleteExpense(int id) async {
    final client = await _net.client();
    if (client == null) {
      await (_db.delete(_db.expenses)..where((x) => x.id.equals(id))).go();
      return;
    }
    try {
      await client.deleteObject('/api/v1/expenses/$id');
    } finally {
      client.dispose();
    }
  }
}

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class DashboardRepository {
  final _db = getIt<AppDatabase>();

  Future<double> getTodaySales() async {
    final sales = await _db.select(_db.sales).get();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return sales
        .where((s) =>
            s.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
            s.createdAt.isBefore(end))
        .fold<double>(0, (sum, s) => sum + s.totalTtc);
  }

  Future<int> getTodaySalesCount() async {
    final sales = await _db.select(_db.sales).get();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return sales
        .where((s) =>
            s.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
            s.createdAt.isBefore(end))
        .length;
  }

  Future<int> getLowStockCount() async {
    final products = await _db.select(_db.products).get();
    return products.where((p) => p.qtyStock <= p.thresholdAlert).length;
  }

  Future<double> getOpenCashBalance() async {
    final sessions = await (_db.select(_db.cashSessions)
          ..where((s) => s.status.equals('open')))
        .get();
    if (sessions.isEmpty) return 0;
    final session = sessions.first;
    final movements = await (_db.select(_db.cashMovements)
          ..where((m) => m.sessionId.equals(session.id)))
        .get();
    double balance = session.openingBalance;
    for (final m in movements) {
      if (m.type == 'in') {
        balance += m.amount;
      } else {
        balance -= m.amount;
      }
    }
    return balance;
  }

  Future<bool> hasOpenCashSession() async {
    final sessions = await (_db.select(_db.cashSessions)
          ..where((s) => s.status.equals('open')))
        .get();
    return sessions.isNotEmpty;
  }
}

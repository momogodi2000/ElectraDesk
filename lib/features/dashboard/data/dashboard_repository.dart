import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class DashboardRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<double> getTodaySales() async {
    final client = await _net.client();
    if (client != null) {
      try {
        final response = await client.getObject(
          '/api/v1/dashboard/today-sales',
        );
        return (response?['value'] as num?)?.toDouble() ?? 0;
      } finally {
        client.dispose();
      }
    }
    final sales = await _db.select(_db.sales).get();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return sales
        .where(
          (s) =>
              s.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
              s.createdAt.isBefore(end),
        )
        .fold<double>(0, (sum, s) => sum + s.totalTtc);
  }

  Future<int> getTodaySalesCount() async {
    final client = await _net.client();
    if (client != null) {
      try {
        final response = await client.getObject(
          '/api/v1/dashboard/today-sales-count',
        );
        return (response?['value'] as num?)?.toInt() ?? 0;
      } finally {
        client.dispose();
      }
    }
    final sales = await _db.select(_db.sales).get();
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = start.add(const Duration(days: 1));
    return sales
        .where(
          (s) =>
              s.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
              s.createdAt.isBefore(end),
        )
        .length;
  }

  Future<int> getLowStockCount() async {
    final client = await _net.client();
    if (client != null) {
      try {
        final response = await client.getObject(
          '/api/v1/dashboard/low-stock-count',
        );
        return (response?['value'] as num?)?.toInt() ?? 0;
      } finally {
        client.dispose();
      }
    }
    final products = await _db.select(_db.products).get();
    return products.where((p) => p.qtyStock <= p.thresholdAlert).length;
  }

  Future<double> getOpenCashBalance() async {
    final client = await _net.client();
    if (client != null) {
      try {
        final response = await client.getObject(
          '/api/v1/dashboard/open-cash-balance',
        );
        return (response?['value'] as num?)?.toDouble() ?? 0;
      } finally {
        client.dispose();
      }
    }
    final sessions = await (_db.select(
      _db.cashSessions,
    )..where((s) => s.status.equals('open'))).get();
    if (sessions.isEmpty) return 0;
    final session = sessions.first;
    final movements = await (_db.select(
      _db.cashMovements,
    )..where((m) => m.sessionId.equals(session.id))).get();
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
    final client = await _net.client();
    if (client != null) {
      try {
        final response = await client.getObject(
          '/api/v1/dashboard/has-open-cash-session',
        );
        return response?['value'] == true;
      } finally {
        client.dispose();
      }
    }
    final sessions = await (_db.select(
      _db.cashSessions,
    )..where((s) => s.status.equals('open'))).get();
    return sessions.isNotEmpty;
  }
}

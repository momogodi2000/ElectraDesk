import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class AccountingRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Sale>> getSalesInRange(DateTime start, DateTime end) async {
    final client = await _net.client();
    if (client == null) {
      final startBound = start.subtract(const Duration(seconds: 1));
      final endBound = end.add(const Duration(days: 1));
      return (_db.select(_db.sales)
            ..where(
              (s) =>
                  s.createdAt.isBiggerOrEqualValue(startBound) &
                  s.createdAt.isSmallerOrEqualValue(endBound),
            )
            ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
          .get();
    }
    try {
      final items = await client.getItems(
        '/api/v1/sales',
        query: {
          'start': start.subtract(const Duration(seconds: 1)).toIso8601String(),
          'end': end.add(const Duration(days: 1)).toIso8601String(),
        },
      );
      return items.map(Sale.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<double> getTotalSalesInRange(DateTime start, DateTime end) async {
    final sales = await getSalesInRange(start, end);
    return sales.fold<double>(0, (sum, s) => sum + s.totalTtc);
  }
}

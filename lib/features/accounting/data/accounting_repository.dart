import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class AccountingRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Sale>> getSalesInRange(DateTime start, DateTime end) async {
    final startBound = start.subtract(const Duration(seconds: 1));
    final endBound = end.add(const Duration(days: 1));
    return (_db.select(_db.sales)
          ..where((s) =>
              s.createdAt.isBiggerOrEqualValue(startBound) &
              s.createdAt.isSmallerOrEqualValue(endBound))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<double> getTotalSalesInRange(DateTime start, DateTime end) async {
    final sales = await getSalesInRange(start, end);
    return sales.fold<double>(0, (sum, s) => sum + s.totalTtc);
  }
}

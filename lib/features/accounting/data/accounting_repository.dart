import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class AccountingRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Sale>> getSalesInRange(DateTime start, DateTime end) async {
    final sales = await _db.select(_db.sales).get();
    return sales
        .where((s) =>
            s.createdAt.isAfter(start.subtract(const Duration(seconds: 1))) &&
            s.createdAt.isBefore(end.add(const Duration(days: 1))))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<double> getTotalSalesInRange(DateTime start, DateTime end) async {
    final sales = await getSalesInRange(start, end);
    return sales.fold<double>(0, (sum, s) => sum + s.totalTtc);
  }
}

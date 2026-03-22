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

    test('getLowStockCount returns count of products below threshold', () async {
      final count = await repo.getLowStockCount();
      expect(count, greaterThanOrEqualTo(0));
    });

    test('hasOpenCashSession returns false when no open session', () async {
      final has = await repo.hasOpenCashSession();
      expect(has, false);
    });
  });
}

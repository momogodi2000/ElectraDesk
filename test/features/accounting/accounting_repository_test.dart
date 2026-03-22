import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountingRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = AccountingRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('AccountingRepository', () {
    test('getSalesInRange returns empty when no sales', () async {
      final sales = await repo.getSalesInRange(
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 31),
      );
      expect(sales, isEmpty);
    });

    test('getTotalSalesInRange returns 0 when no sales', () async {
      final total = await repo.getTotalSalesInRange(
        DateTime(2025, 1, 1),
        DateTime(2025, 1, 31),
      );
      expect(total, 0);
    });
  });
}

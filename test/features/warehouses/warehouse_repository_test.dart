import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/warehouses/data/warehouse_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late WarehouseRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = WarehouseRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('WarehouseRepository', () {
    test('getAllWarehouses returns seeded default', () async {
      final list = await repo.getAllWarehouses();
      expect(list, isNotEmpty);
      expect(list.any((w) => w.name == 'Principal'), isTrue);
    });

    test('getDefaultWarehouse returns warehouse with isDefault=1', () async {
      final w = await repo.getDefaultWarehouse();
      expect(w, isNotNull);
      expect(w!.name, 'Principal');
      expect(w.isDefault, 1);
    });

    test('insertWarehouse and getAllWarehouses', () async {
      await repo.insertWarehouse(WarehousesCompanion.insert(
        name: 'Entrepôt B',
        address: const Value('Adresse B'),
        isDefault: const Value(0),
      ));
      final list = await repo.getAllWarehouses();
      expect(list.length, greaterThanOrEqualTo(2));
      expect(list.any((w) => w.name == 'Entrepôt B'), isTrue);
    });

    test('updateWarehouse', () async {
      final list = await repo.getAllWarehouses();
      final w = list.first;
      await repo.updateWarehouse(w.copyWith(name: 'Updated Name'));
      final list2 = await repo.getAllWarehouses();
      final found = list2.firstWhere((x) => x.id == w.id);
      expect(found.name, 'Updated Name');
    });

    test('deleteWarehouse removes warehouse', () async {
      final id = await repo.insertWarehouse(WarehousesCompanion.insert(
        name: 'ToDelete',
        isDefault: const Value(0),
      ));
      await repo.deleteWarehouse(id);
      final list = await repo.getAllWarehouses();
      expect(list.any((w) => w.id == id), isFalse);
    });
  });
}

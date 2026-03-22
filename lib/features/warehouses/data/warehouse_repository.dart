import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class WarehouseRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Warehouse>> getAllWarehouses() =>
      _db.select(_db.warehouses).get();

  Future<Warehouse?> getDefaultWarehouse() async {
    final list = await (_db.select(_db.warehouses)
          ..where((w) => w.isDefault.equals(1)))
        .get();
    return list.isNotEmpty ? list.first : null;
  }

  Future<int> insertWarehouse(WarehousesCompanion w) =>
      _db.into(_db.warehouses).insert(w);

  Future<void> updateWarehouse(Warehouse w) =>
      _db.update(_db.warehouses).replace(w);

  Future<void> deleteWarehouse(int id) =>
      (_db.delete(_db.warehouses)..where((x) => x.id.equals(id))).go();
}

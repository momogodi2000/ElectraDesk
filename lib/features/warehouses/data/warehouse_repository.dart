import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class WarehouseRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Warehouse>> getAllWarehouses() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.warehouses).get();
    try {
      final items = await client.getItems('/api/v1/warehouses');
      return items.map(Warehouse.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<Warehouse?> getDefaultWarehouse() async {
    final list = await getAllWarehouses();
    for (final w in list) {
      if (w.isDefault == 1) return w;
    }
    return list.isNotEmpty ? list.first : null;
  }

  Future<int> insertWarehouse(WarehousesCompanion w) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.warehouses).insert(w);
    try {
      final id = await client.postObject('/api/v1/warehouses', {
        'name': w.name.value,
        'address': w.address.present ? w.address.value : null,
        'isDefault': w.isDefault.present ? w.isDefault.value : 0,
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<void> updateWarehouse(Warehouse w) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.warehouses).replace(w);
      return;
    }
    try {
      await client.putObject('/api/v1/warehouses/${w.id}', w.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<void> deleteWarehouse(int id) async {
    final client = await _net.client();
    if (client == null) {
      await (_db.delete(_db.warehouses)..where((x) => x.id.equals(id))).go();
      return;
    }
    try {
      await client.deleteObject('/api/v1/warehouses/$id');
    } finally {
      client.dispose();
    }
  }
}

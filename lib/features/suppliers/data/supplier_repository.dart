import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class SupplierRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Supplier>> getAllSuppliers() => _db.select(_db.suppliers).get();

  Future<Supplier?> getSupplierById(int id) =>
      (_db.select(_db.suppliers)..where((s) => s.id.equals(id)))
          .getSingleOrNull();

  Future<List<Supplier>> searchSuppliers(String query) async {
    if (query.isEmpty) return getAllSuppliers();
    final q = query.toLowerCase();
    final all = await getAllSuppliers();
    return all.where((s) {
      return s.name.toLowerCase().contains(q) ||
          (s.phone?.toLowerCase().contains(q) ?? false) ||
          (s.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<int> insertSupplier(SuppliersCompanion supplier) =>
      _db.into(_db.suppliers).insert(supplier);

  Future<bool> updateSupplier(Supplier supplier) async {
    await _db.update(_db.suppliers).replace(supplier);
    return true;
  }

  Future<int> deleteSupplier(int id) =>
      (_db.delete(_db.suppliers)..where((s) => s.id.equals(id))).go();
}

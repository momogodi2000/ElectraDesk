import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class SupplierRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Supplier>> getAllSuppliers() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.suppliers).get();
    try {
      final items = await client.getItems('/api/v1/suppliers');
      return items.map(Supplier.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<Supplier?> getSupplierById(int id) async {
    final list = await getAllSuppliers();
    for (final s in list) {
      if (s.id == id) return s;
    }
    return null;
  }

  Future<List<Supplier>> searchSuppliers(String query) async {
    final all = await getAllSuppliers();
    if (query.isEmpty) return all;
    final q = query.toLowerCase();
    return all.where((s) {
      return s.name.toLowerCase().contains(q) ||
          (s.phone?.toLowerCase().contains(q) ?? false) ||
          (s.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<int> insertSupplier(SuppliersCompanion row) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.suppliers).insert(row);
    try {
      final id = await client.postObject('/api/v1/suppliers', {
        'name': row.name.value,
        'phone': row.phone.present ? row.phone.value : null,
        'email': row.email.present ? row.email.value : null,
        'address': row.address.present ? row.address.value : null,
        'paymentTerms': row.paymentTerms.present ? row.paymentTerms.value : null,
        'createdAt': row.createdAt.value.toIso8601String(),
        'updatedAt': row.updatedAt.value.toIso8601String(),
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<bool> updateSupplier(Supplier row) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.suppliers).replace(row);
      return true;
    }
    try {
      return client.putObject('/api/v1/suppliers/${row.id}', row.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<int> deleteSupplier(int id) async {
    final client = await _net.client();
    if (client == null) {
      return (_db.delete(_db.suppliers)..where((s) => s.id.equals(id))).go();
    }
    try {
      final ok = await client.deleteObject('/api/v1/suppliers/$id');
      return ok ? 1 : 0;
    } finally {
      client.dispose();
    }
  }
}

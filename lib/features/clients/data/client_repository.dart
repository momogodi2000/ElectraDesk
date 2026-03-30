import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class ClientRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Client>> getAllClients() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.clients).get();
    try {
      final items = await client.getItems('/api/v1/clients');
      return items.map(Client.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<Client?> getClientById(int id) async {
    final list = await getAllClients();
    for (final c in list) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<List<Client>> searchClients(String query) async {
    final all = await getAllClients();
    if (query.isEmpty) return all;
    final q = query.toLowerCase();
    return all.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<int> insertClient(ClientsCompanion clientRow) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.clients).insert(clientRow);
    try {
      final id = await client.postObject('/api/v1/clients', {
        'name': clientRow.name.value,
        'phone': clientRow.phone.present ? clientRow.phone.value : null,
        'email': clientRow.email.present ? clientRow.email.value : null,
        'address': clientRow.address.present ? clientRow.address.value : null,
        'nifCni': clientRow.nifCni.present ? clientRow.nifCni.value : null,
        'loyaltyPoints':
            clientRow.loyaltyPoints.present ? clientRow.loyaltyPoints.value : 0,
        'createdAt': clientRow.createdAt.value.toIso8601String(),
        'updatedAt': clientRow.updatedAt.value.toIso8601String(),
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<bool> updateClient(Client row) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.clients).replace(row);
      return true;
    }
    try {
      return client.putObject('/api/v1/clients/${row.id}', row.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<int> deleteClient(int id) async {
    final client = await _net.client();
    if (client == null) {
      return (_db.delete(_db.clients)..where((c) => c.id.equals(id))).go();
    }
    try {
      final ok = await client.deleteObject('/api/v1/clients/$id');
      return ok ? 1 : 0;
    } finally {
      client.dispose();
    }
  }
}

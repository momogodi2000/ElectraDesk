import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class ClientRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Client>> getAllClients() => _db.select(_db.clients).get();

  Future<Client?> getClientById(int id) =>
      (_db.select(_db.clients)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<List<Client>> searchClients(String query) async {
    if (query.isEmpty) return getAllClients();
    final q = query.toLowerCase();
    final all = await getAllClients();
    return all.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<int> insertClient(ClientsCompanion client) =>
      _db.into(_db.clients).insert(client);

  Future<bool> updateClient(Client client) async {
    await _db.update(_db.clients).replace(client);
    return true;
  }

  Future<int> deleteClient(int id) =>
      (_db.delete(_db.clients)..where((c) => c.id.equals(id))).go();
}

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ClientRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = ClientRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('ClientRepository', () {
    test('getAllClients returns empty initially', () async {
      final list = await repo.getAllClients();
      expect(list, isEmpty);
    });

    test('insertClient and getAllClients', () async {
      final now = DateTime.now();
      await repo.insertClient(ClientsCompanion.insert(
        name: 'Client Test',
        createdAt: now,
        updatedAt: now,
      ));
      final list = await repo.getAllClients();
      expect(list.length, 1);
      expect(list.first.name, 'Client Test');
    });

    test('getClientById returns inserted client', () async {
      final now = DateTime.now();
      final id = await repo.insertClient(ClientsCompanion.insert(
        name: 'ById Client',
        createdAt: now,
        updatedAt: now,
      ));
      final client = await repo.getClientById(id);
      expect(client, isNotNull);
      expect(client!.name, 'ById Client');
    });

    test('searchClients filters by name, phone, email', () async {
      final now = DateTime.now();
      await repo.insertClient(ClientsCompanion.insert(
        name: 'Jean Dupont',
        phone: const Value('690000000'),
        email: const Value('jean@example.com'),
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertClient(ClientsCompanion.insert(
        name: 'Marie Martin',
        phone: const Value('680000000'),
        email: const Value('marie@example.com'),
        createdAt: now,
        updatedAt: now,
      ));

      final byName = await repo.searchClients('Jean');
      final byPhone = await repo.searchClients('6800');
      final byMail = await repo.searchClients('jean@');

      expect(byName.length, 1);
      expect(byPhone.length, 1);
      expect(byMail.length, 1);
    });

    test('updateClient and deleteClient', () async {
      final now = DateTime.now();
      final id = await repo.insertClient(ClientsCompanion.insert(
        name: 'To Update',
        createdAt: now,
        updatedAt: now,
      ));

      final c = (await repo.getAllClients()).first;
      final ok = await repo.updateClient(c.copyWith(name: 'Updated Name'));
      expect(ok, isTrue);
      expect((await repo.getClientById(id))!.name, 'Updated Name');

      final deleted = await repo.deleteClient(id);
      expect(deleted, 1);
      expect(await repo.getClientById(id), isNull);
    });
  });
}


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

    test('searchClients filters by name', () async {
      final now = DateTime.now();
      await repo.insertClient(ClientsCompanion.insert(
        name: 'Jean Dupont',
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertClient(ClientsCompanion.insert(
        name: 'Marie Martin',
        createdAt: now,
        updatedAt: now,
      ));
      final found = await repo.searchClients('Jean');
      expect(found.length, 1);
      expect(found.first.name, 'Jean Dupont');
    });
  });
}

import 'package:flutter_test/flutter_test.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';

import '../../helpers/test_database.dart';

void main() {
  group('Repository switching', () {
    test('ClientRepository uses LAN API in CLIENT mode', () async {
      final masterDb = await createTestDatabase();
      final clientDb = await createTestDatabase();
      addTearDown(masterDb.close);

      final server = LanServerService(masterDb);
      await server.start(
        bindHost: '127.0.0.1',
        bindPort: 0,
        sharedToken: 'switch-token',
      );
      addTearDown(server.stop);

      await clientDb.into(clientDb.settings).insert(
            SettingsCompanion.insert(key: 'network_mode', value: 'CLIENT'),
          );
      await clientDb.into(clientDb.settings).insert(
            SettingsCompanion.insert(key: 'master_ip', value: '127.0.0.1'),
          );
      await clientDb.into(clientDb.settings).insert(
            SettingsCompanion.insert(
              key: 'master_port',
              value: '${server.port!}',
            ),
          );
      await clientDb.into(clientDb.settings).insert(
            SettingsCompanion.insert(key: 'shared_token', value: 'switch-token'),
          );

      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      getIt.registerSingleton<AppDatabase>(clientDb, dispose: (db) => db.close());
      getIt.registerSingleton<NetworkConfigRepository>(
        NetworkConfigRepository(clientDb),
      );

      final repo = ClientRepository();
      final now = DateTime.now();
      final createdId = await repo.insertClient(
        ClientsCompanion.insert(
          name: 'Remote Client',
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(createdId, greaterThan(0));

      final remoteRows = await masterDb.select(masterDb.clients).get();
      final localRows = await clientDb.select(clientDb.clients).get();
      expect(remoteRows.length, 1);
      expect(remoteRows.first.name, 'Remote Client');
      expect(localRows, isEmpty);

      final fetched = await repo.getAllClients();
      expect(fetched.length, 1);
      expect(fetched.first.name, 'Remote Client');

      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
    });
  });
}

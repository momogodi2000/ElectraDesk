import 'package:get_it/get_it.dart';

import '../config/app_data_path_service.dart';
import '../config/secure_credentials_service.dart';
import '../database/app_database.dart';
import '../catalog/catalog_server_service.dart';
import '../network/lan_server_service.dart';
import '../network/network_config_repository.dart';

final getIt = GetIt.I;

Future<void> initDependencies() async {
  final dbPath = await AppDataPathService.getDatabasePath();

  getIt.registerSingleton<AppDatabase>(
    AppDatabase(path: dbPath),
    dispose: (db) => db.close(),
  );
  getIt.registerSingleton<NetworkConfigRepository>(
    NetworkConfigRepository(getIt<AppDatabase>()),
  );
  getIt.registerSingleton<LanServerService>(
    LanServerService(getIt<AppDatabase>()),
    dispose: (s) => s.stop(),
  );
  getIt.registerSingleton<CatalogServerService>(
    CatalogServerService(getIt<AppDatabase>()),
    dispose: (s) => s.stop(),
  );
  getIt.registerSingleton<SecureCredentialsService>(SecureCredentialsService());
}

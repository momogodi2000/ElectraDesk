import 'package:get_it/get_it.dart';

import '../config/app_data_path_service.dart';
import '../config/secure_credentials_service.dart';
import '../database/app_database.dart';

final getIt = GetIt.I;

Future<void> initDependencies() async {
  final dbPath = await AppDataPathService.getDatabasePath();

  getIt.registerSingleton<AppDatabase>(
    AppDatabase(path: dbPath),
    dispose: (db) => db.close(),
  );
  getIt.registerSingleton<SecureCredentialsService>(SecureCredentialsService());
}

import 'package:get_it/get_it.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/app_database.dart';

final getIt = GetIt.I;

Future<void> initDependencies() async {
  final appDir = await getApplicationDocumentsDirectory();
  final dbPath = p.join(appDir.path, 'gbe_app.db');

  getIt.registerSingleton<AppDatabase>(
    AppDatabase(path: dbPath),
    dispose: (db) => db.close(),
  );
}

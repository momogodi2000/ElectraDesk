import 'dart:io';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:path/path.dart' as p;

/// Creates an AppDatabase in a temporary directory for testing
Future<AppDatabase> createTestDatabase() async {
  final tempDir = await Directory.systemTemp.createTemp('electradesk_test');
  final path = p.join(tempDir.path, 'test.db');
  return AppDatabase(path: path);
}

/// Registers a test database in GetIt, replacing any existing
Future<void> registerTestDatabase() async {
  if (getIt.isRegistered<AppDatabase>()) {
    await getIt<AppDatabase>().close();
    getIt.unregister<AppDatabase>();
  }
  final db = await createTestDatabase();
  getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
}

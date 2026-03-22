import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Backup and restore database
class BackupService {
  Future<String> getDbPath() async {
    final dir = await getApplicationDocumentsDirectory();
    return p.join(dir.path, 'electradesk.db');
  }

  /// Export current DB to a file
  Future<File> exportTo(String destinationPath) async {
    final dbPath = await getDbPath();
    final source = File(dbPath);
    if (!await source.exists()) {
      throw Exception('Database file not found');
    }
    final dest = File(destinationPath);
    await source.copy(dest.path);
    return dest;
  }

  /// Restore from a file (caller must close and reopen DB)
  Future<void> restoreFrom(String sourcePath) async {
    final dbPath = await getDbPath();
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw Exception('Backup file not found');
    }
    final dest = File(dbPath);
    await dest.writeAsBytes(await source.readAsBytes());
  }
}

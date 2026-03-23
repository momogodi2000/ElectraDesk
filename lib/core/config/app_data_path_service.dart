import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Provides the app data directory on the OS drive (where the OS is installed).
/// On Windows: uses ProgramData (e.g. C:\ProgramData\ElectraDesk)
/// On other platforms: falls back to application documents directory.
class AppDataPathService {
  static const String _appDataFolder = 'ElectraDesk';

  /// Returns the app data root directory. Creates it if it doesn't exist.
  static Future<Directory> getAppDataDirectory() async {
    Directory dir;
    if (Platform.isWindows) {
      if (kDebugMode) {
        try {
          final docs = await getApplicationDocumentsDirectory();
          // Dev DB: C:\Users\<USER>\Documents\ElectraDesk\dev\
          dir = Directory(p.join(docs.path, _appDataFolder, 'dev'));
        } catch (_) {
          // Unit tests may run without `path_provider` plugin registration.
          // Keep tests hermetic by using a temp fallback.
          dir = Directory(p.join(Directory.systemTemp.path, _appDataFolder, 'dev'));
        }
      } else {
        // Prod DB: C:\ProgramData\ElectraDesk\
        final programData = Platform.environment['ProgramData'] ?? r'C:\ProgramData';
        dir = Directory(p.join(programData, _appDataFolder));
      }
    } else {
      try {
        final base = await getApplicationDocumentsDirectory();
        // Keep behavior identical on non-Windows platforms.
        dir = Directory(p.join(base.path, _appDataFolder));
      } catch (_) {
        dir = Directory(p.join(Directory.systemTemp.path, _appDataFolder));
      }
    }
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Returns the path to the database file.
  static Future<String> getDatabasePath() async {
    final dir = await getAppDataDirectory();
    return p.join(dir.path, 'electradesk.db');
  }

  /// Returns the path to the logo storage directory.
  static Future<String> getLogoDirectoryPath() async {
    final dir = await getAppDataDirectory();
    final logoDir = p.join(dir.path, 'electradesk_logo');
    final d = Directory(logoDir);
    if (!await d.exists()) await d.create(recursive: true);
    return logoDir;
  }

  /// Returns the path for exports/reports when using default location.
  static Future<Directory> getExportsDirectory() async {
    return getAppDataDirectory();
  }
}

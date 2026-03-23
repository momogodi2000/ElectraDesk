import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/features/backup/services/backup_service.dart';

void main() {
  late BackupService service;

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    service = BackupService();
  });

  group('BackupService', () {
    test('getDbPath returns path ending with electradesk.db', () async {
      final path = await service.getDbPath();
      expect(path, isNotEmpty);
      expect(path, endsWith('electradesk.db'));
    });

    test('exportTo throws when source db does not exist', () async {
      final tempDir = await Directory.systemTemp.createTemp('backup_test');
      final exportPath = '${tempDir.path}/out.db';
      expect(
        () => service.exportTo(exportPath),
        throwsException,
      );
    });
  });
}

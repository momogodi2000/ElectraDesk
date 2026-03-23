import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/features/reports/services/drive_backup_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('DriveBackupService', () {
    test('signIn handles failure path gracefully', () async {
      final service = DriveBackupService();
      final result = await service.signIn();
      expect(result.success, isFalse);
      expect(result.error, isNotNull);
    });

    test('uploadReport handles non-authenticated/error path', () async {
      final service = DriveBackupService();
      final f = File('${(await Directory.systemTemp.createTemp('drive')).path}/r.pdf')
        ..writeAsStringSync('x');

      final result = await service.uploadReport(file: f, fileName: 'r.pdf');
      expect(result.success, isFalse);
      expect(result.error, isNotNull);
    });
  });
}


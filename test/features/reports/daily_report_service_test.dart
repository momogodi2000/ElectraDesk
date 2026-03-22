import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/daily_report_service.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late DailyReportService service;

  setUp(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    service = DailyReportService();
    // Use temp dir to avoid path_provider plugin in tests
    service.outputDirectory = await Directory.systemTemp.createTemp('report_test');
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('DailyReportService', () {
    test('generateReport creates a PDF file', () async {
      final file = await service.generateReport(DateTime(2025, 3, 22));
      expect(file, isA<File>());
      expect(await file.exists(), true);
      expect(file.path, contains('rapport_20250322'));
    });

    test('generateReport PDF has content', () async {
      final file = await service.generateReport(DateTime(2025, 3, 22));
      final bytes = await file.readAsBytes();
      expect(bytes.length, greaterThan(100));
      // PDF magic bytes
      expect(bytes[0], 0x25); // %
      expect(bytes[1], 0x50); // P
      expect(bytes[2], 0x44); // D
      expect(bytes[3], 0x46); // F
    });
  });
}

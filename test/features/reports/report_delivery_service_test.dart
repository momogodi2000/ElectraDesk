import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/daily_report_service.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';
import 'package:electradesk/features/reports/services/report_delivery_service.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late DailyReportService dailyReport;
  late ReportDeliveryService service;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    dailyReport = DailyReportService();
    dailyReport.outputDirectory =
        await Directory.systemTemp.createTemp('rd_test');
    service = ReportDeliveryService(dailyReport: dailyReport);
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('ReportDeliveryService', () {
    test('deliverReport generates report and logs when sendEmail and backup false',
        () async {
      final config = SmtpConfig(
        host: '',
        port: 587,
        username: '',
        password: '',
      );
      final result = await service.deliverReport(
        date: DateTime(2025, 3, 22),
        smtpConfig: config,
        sendEmail: false,
        backupToDrive: false,
      );
      expect(result.success, isTrue);
      expect(result.pdfPath, isNotNull);
      final logs = await db.select(db.dailyReportLog).get();
      expect(logs.length, 1);
      expect(logs.first.status, 'completed');
    });
  });
}

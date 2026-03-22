import 'dart:io';

import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/daily_report_service.dart';
import 'package:electradesk/features/reports/services/drive_backup_service.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';

/// Orchestrates report generation, email send, and Drive backup
class ReportDeliveryService {
  ReportDeliveryService({
    DailyReportService? dailyReport,
    EmailReportService? emailService,
    DriveBackupService? driveService,
  })  : _dailyReport = dailyReport ?? DailyReportService(),
        _emailService = emailService ?? EmailReportService(),
        _driveService = driveService ?? DriveBackupService();

  final DailyReportService _dailyReport;
  final EmailReportService _emailService;
  final DriveBackupService _driveService;

  Future<ReportDeliveryResult> deliverReport({
    required DateTime date,
    required SmtpConfig smtpConfig,
    bool sendEmail = true,
    bool backupToDrive = false,
  }) async {
    final db = getIt<AppDatabase>();
    File? pdfFile;

    try {
      pdfFile = await _dailyReport.generateReport(date);
      final pdfPath = pdfFile.path;
      DateTime? emailSentAt;
      DateTime? driveSyncedAt;
      String status = 'pending';

      if (sendEmail && smtpConfig.isConfigured) {
        final emailResult = await _emailService.sendReport(
          pdfFile: pdfFile,
          reportDate: date,
          config: smtpConfig,
        );
        if (emailResult.success) {
          emailSentAt = DateTime.now();
        } else {
          status = 'email_failed';
          return ReportDeliveryResult(
            success: false,
            error: emailResult.error,
            emailSent: false,
            driveBackedUp: false,
          );
        }
      }

      if (backupToDrive) {
        final driveResult = await _driveService.uploadReport(
          file: pdfFile,
          fileName: pdfFile.path.split(Platform.pathSeparator).last,
        );
        if (driveResult.success) {
          driveSyncedAt = DateTime.now();
        } else {
          status = 'drive_failed';
          return ReportDeliveryResult(
            success: false,
            error: driveResult.error,
            emailSent: emailSentAt != null,
            driveBackedUp: false,
          );
        }
      }

      status = 'completed';
      await db.into(db.dailyReportLog).insert(
            DailyReportLogCompanion.insert(
              reportDate: date,
              pdfPath: Value(pdfPath),
              emailSentAt: Value(emailSentAt),
              driveSyncedAt: Value(driveSyncedAt),
              status: status,
            ),
          );

      return ReportDeliveryResult(
        success: true,
        pdfPath: pdfPath,
        emailSent: emailSentAt != null,
        driveBackedUp: driveSyncedAt != null,
      );
    } finally {
      // Keep file for now - could delete after successful delivery
    }
  }
}

class ReportDeliveryResult {
  ReportDeliveryResult({
    required this.success,
    this.pdfPath,
    this.error,
    this.emailSent = false,
    this.driveBackedUp = false,
  });
  final bool success;
  final String? pdfPath;
  final String? error;
  final bool emailSent;
  final bool driveBackedUp;
}

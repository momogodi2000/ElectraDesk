import 'dart:async';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/report_delivery_service.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';

/// Runs scheduled report generation at configured time
class ScheduledReportService {
  Timer? _timer;
  final _delivery = ReportDeliveryService();

  Future<String> _getScheduleTime() async {
    final db = getIt<AppDatabase>();
    final rows = await (db.select(db.settings)..where((s) => s.key.equals('report_schedule_time'))).get();
    return rows.isEmpty ? '08:00' : rows.first.value;
  }

  Future<SmtpConfig> _getSmtpConfig() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    String host = '', user = '', pass = '';
    int port = 587;
    bool useTls = true;
    String recipient = '';
    for (final s in settings) {
      switch (s.key) {
        case 'smtp_host':
          host = s.value;
          break;
        case 'smtp_port':
          port = int.tryParse(s.value) ?? 587;
          break;
        case 'smtp_username':
          user = s.value;
          break;
        case 'smtp_password':
          pass = s.value;
          break;
        case 'smtp_recipient':
          recipient = s.value;
          break;
        case 'smtp_use_tls':
          useTls = s.value == '1';
          break;
        default:
          break;
      }
    }
    return SmtpConfig(
      host: host,
      port: port,
      username: user,
      password: pass,
      useTls: useTls,
      recipientEmail: recipient,
    );
  }

  void start() {
    _scheduleNext();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _scheduleNext() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    final enabled = settings.any((s) => s.key == 'report_schedule_enabled' && s.value == '1');
    if (!enabled) {
      _timer = Timer(const Duration(minutes: 5), _scheduleNext);
      return;
    }
    final timeStr = await _getScheduleTime();
    final parts = timeStr.split(':');
    final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '8') ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '0') ?? 0;
    var next = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day, hour, minute);
    if (next.isBefore(DateTime.now())) {
      next = next.add(const Duration(days: 1));
    }
    final delay = next.difference(DateTime.now());
    _timer?.cancel();
    _timer = Timer(delay, () async {
      await _runReport();
      _scheduleNext();
    });
  }

  Future<void> _runReport() async {
    try {
      final config = await _getSmtpConfig();
      final db = getIt<AppDatabase>();
      final settings = await db.select(db.settings).get();
      var sendEmail = false;
      var backupDrive = false;
      for (final s in settings) {
        if (s.key == 'report_send_email') sendEmail = s.value == '1';
        if (s.key == 'report_backup_drive') backupDrive = s.value == '1';
      }
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await _delivery.deliverReport(
        date: yesterday,
        smtpConfig: config,
        sendEmail: sendEmail,
        backupToDrive: backupDrive,
      );
    } catch (_) {}
  }
}

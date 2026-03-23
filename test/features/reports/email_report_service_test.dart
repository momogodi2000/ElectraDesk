import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';

void main() {
  group('SmtpConfig', () {
    test('isConfigured returns false when host is empty', () {
      const config = SmtpConfig(host: '', port: 587, username: 'user', password: 'pass');
      expect(config.isConfigured, false);
    });

    test('isConfigured returns false when username is empty', () {
      const config = SmtpConfig(host: 'smtp.example.com', port: 587, username: '', password: 'pass');
      expect(config.isConfigured, false);
    });

    test('isConfigured returns false when password is empty', () {
      const config = SmtpConfig(host: 'smtp.example.com', port: 587, username: 'user', password: '');
      expect(config.isConfigured, false);
    });

    test('isConfigured returns true when all required fields are set', () {
      const config = SmtpConfig(host: 'smtp.example.com', port: 587, username: 'user', password: 'pass');
      expect(config.isConfigured, true);
    });
  });

  group('EmailReportService', () {
    test('sendReport fails when config is incomplete', () async {
      final service = EmailReportService();
      final file = File('${(await Directory.systemTemp.createTemp('mail')).path}/x.pdf')
        ..writeAsStringSync('pdf');

      final res = await service.sendReport(
        pdfFile: file,
        reportDate: DateTime(2025, 3, 22),
        config: const SmtpConfig(host: '', port: 587, username: 'u', password: 'p'),
      );

      expect(res.success, isFalse);
      expect(res.error, isNotNull);
    });

    test('sendReport catches smtp/network exception', () async {
      final service = EmailReportService();
      final file = File('${(await Directory.systemTemp.createTemp('mail2')).path}/x.pdf')
        ..writeAsStringSync('pdf');

      final res = await service.sendReport(
        pdfFile: file,
        reportDate: DateTime(2025, 3, 22),
        config: const SmtpConfig(
          host: 'invalid.host.local',
          port: 587,
          username: 'user@test.com',
          password: 'bad',
          useTls: true,
        ),
      );

      expect(res.success, isFalse);
      expect(res.error, isNotNull);
      expect(res.stackTrace, isNotNull);
    });
  });
}


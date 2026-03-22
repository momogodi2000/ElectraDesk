import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';

void main() {
  group('SmtpConfig', () {
    test('isConfigured returns false when host is empty', () {
      const config = SmtpConfig(
        host: '',
        port: 587,
        username: 'user',
        password: 'pass',
      );
      expect(config.isConfigured, false);
    });

    test('isConfigured returns false when username is empty', () {
      const config = SmtpConfig(
        host: 'smtp.example.com',
        port: 587,
        username: '',
        password: 'pass',
      );
      expect(config.isConfigured, false);
    });

    test('isConfigured returns false when password is empty', () {
      const config = SmtpConfig(
        host: 'smtp.example.com',
        port: 587,
        username: 'user',
        password: '',
      );
      expect(config.isConfigured, false);
    });

    test('isConfigured returns true when all required fields are set', () {
      const config = SmtpConfig(
        host: 'smtp.example.com',
        port: 587,
        username: 'user',
        password: 'pass',
      );
      expect(config.isConfigured, true);
    });
  });
}

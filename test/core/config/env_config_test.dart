import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:electradesk/core/config/env_config.dart';

void main() {
  setUpAll(() async {
    try {
      await dotenv.load(fileName: '.env');
    } catch (_) {}
  });

  group('EnvConfig', () {
    test('smtpPort returns 587 as default', () {
      expect(EnvConfig.smtpPort, 587);
    });

    test('smtpUseTls returns true by default', () {
      expect(EnvConfig.smtpUseTls, true);
    });

    test('appName returns ElectraDesk as default', () {
      expect(EnvConfig.appName, 'ElectraDesk');
    });
  });
}

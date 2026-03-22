import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Loads configuration from .env (optional - falls back to defaults if absent)
class EnvConfig {
  EnvConfig._();

  static String get smtpHost => dotenv.env['SMTP_HOST'] ?? '';
  static int get smtpPort => int.tryParse(dotenv.env['SMTP_PORT'] ?? '587') ?? 587;
  static bool get smtpUseTls => dotenv.env['SMTP_USE_TLS'] != 'false';
  static String get googleClientId => dotenv.env['GOOGLE_CLIENT_ID'] ?? '';
  static String get appName => dotenv.env['APP_NAME'] ?? 'ElectraDesk';
}

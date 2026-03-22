import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores sensitive credentials in secure storage (encrypted)
class SecureCredentialsService {
  SecureCredentialsService({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _smtpPasswordKey = 'electradesk_smtp_password';

  final FlutterSecureStorage _storage;

  Future<void> setSmtpPassword(String password) =>
      _storage.write(key: _smtpPasswordKey, value: password);

  Future<String?> getSmtpPassword() => _storage.read(key: _smtpPasswordKey);

  Future<void> deleteSmtpPassword() => _storage.delete(key: _smtpPasswordKey);
}

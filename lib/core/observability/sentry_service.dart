import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

class SentryService {
  static const _settingsKeyEnabled = 'sentry_enabled';

  static Future<bool> isEnabledFromSettings() async {
    try {
      final db = getIt<AppDatabase>();
      final row = await (db.select(db.settings)
            ..where((s) => s.key.equals(_settingsKeyEnabled)))
          .getSingleOrNull();
      if (row == null) return true; // default enabled if DSN exists
      final v = row.value.trim().toLowerCase();
      if (v == '0' || v == 'false') return false;
      return true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setEnabled(bool enabled) async {
    final db = getIt<AppDatabase>();
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: _settingsKeyEnabled,
            value: enabled ? '1' : '0',
          ),
        );
  }

  static Future<void> initIfConfigured({
    required String dsn,
    required String release,
    required String environment,
  }) async {
    if (kDebugMode) return; // don't pollute production
    if (dsn.trim().isEmpty) return;
    final enabled = await isEnabledFromSettings();
    if (!enabled) return;

    await SentryFlutter.init(
      (options) {
        options.dsn = dsn.trim();
        options.release = release;
        options.environment = environment;
        options.tracesSampleRate = 0.2;
        options.sendDefaultPii = false;
      },
    );
  }
}


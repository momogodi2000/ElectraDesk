import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

class PosthogService {
  PosthogService._();

  static const _settingsKeyEnabled = 'posthog_enabled';
  static const _prefsDistinctIdKey = 'posthog_distinct_id';

  static String _apiKey = '';
  static Uri _host = Uri.parse('https://app.posthog.com');
  static bool _configured = false;

  static Map<String, dynamic> _featureFlags = const {};

  static Future<bool> isEnabledFromSettings() async {
    try {
      final db = getIt<AppDatabase>();
      final row = await (db.select(db.settings)
            ..where((s) => s.key.equals(_settingsKeyEnabled)))
          .getSingleOrNull();
      if (row == null) return true;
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

  static Future<String> _distinctId() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_prefsDistinctIdKey);
    if (existing != null && existing.trim().isNotEmpty) return existing.trim();
    final id = const Uuid().v4();
    await prefs.setString(_prefsDistinctIdKey, id);
    return id;
  }

  static String _hash(String raw) {
    final bytes = utf8.encode(raw);
    return sha256.convert(bytes).toString();
  }

  static Future<void> init({
    required String apiKey,
    required String host,
  }) async {
    if (!kReleaseMode) return;
    final key = apiKey.trim();
    if (key.isEmpty) return;
    final enabled = await isEnabledFromSettings();
    if (!enabled) return;

    _apiKey = key;
    _host = Uri.parse(host.trim().isEmpty ? 'https://app.posthog.com' : host.trim());
    _configured = true;

    // Best-effort: preload feature flags.
    await refreshFeatureFlags();
  }

  static bool get isConfigured => _configured;

  static bool isFeatureEnabled(String key) {
    final v = _featureFlags[key];
    if (v is bool) return v;
    if (v is String) return v.toLowerCase() == 'true';
    if (v is num) return v != 0;
    return false;
  }

  static Future<void> refreshFeatureFlags() async {
    if (!_configured) return;
    try {
      final distinctId = await _distinctId();
      final uri = _host.replace(path: '/decide/', queryParameters: {
        'v': '3',
      });
      final res = await http
          .post(
            uri,
            headers: {'content-type': 'application/json'},
            body: jsonEncode({
              'api_key': _apiKey,
              'distinct_id': _hash(distinctId),
            }),
          )
          .timeout(const Duration(seconds: 3));
      if (res.statusCode < 200 || res.statusCode >= 300) return;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return;
      final flags = decoded['featureFlags'];
      if (flags is Map) {
        _featureFlags = flags.map((k, v) => MapEntry(k.toString(), v));
      }
    } catch (_) {
      // ignore
    }
  }

  static Future<void> capture(
    String event, {
    Map<String, Object?>? properties,
    String? userRole,
  }) async {
    if (!_configured) return;
    try {
      final distinctId = await _distinctId();
      final uri = _host.replace(path: '/capture/');
      final payload = {
        'api_key': _apiKey,
        'event': event,
        'distinct_id': _hash(distinctId),
        'properties': {
          ...?properties,
          ...?(userRole == null ? null : <String, Object?>{'user_role': userRole}),
          'platform': defaultTargetPlatform.name,
        },
        'timestamp': DateTime.now().toUtc().toIso8601String(),
      };
      await http
          .post(
            uri,
            headers: {'content-type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 3));
    } catch (_) {
      // ignore
    }
  }
}


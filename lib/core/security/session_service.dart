import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const _keyLastActivityMs = 'session_last_activity_ms';
  static const _keyTimeoutMinutes = 'session_timeout_minutes';

  static Future<void> markActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _keyLastActivityMs,
        DateTime.now().millisecondsSinceEpoch,
      );
    } catch (_) {}
  }

  static Future<int> timeoutMinutes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getInt(_keyTimeoutMinutes);
      if (v == null || v <= 0) return 15;
      return v.clamp(1, 240);
    } catch (_) {
      return 15;
    }
  }

  static Future<void> setTimeoutMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyTimeoutMinutes, minutes.clamp(1, 240));
  }

  static Future<bool> isExpired() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final last = prefs.getInt(_keyLastActivityMs);
      if (last == null) return false;
      final timeout = await timeoutMinutes();
      final elapsed = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(last),
      );
      return elapsed.inMinutes >= timeout;
    } catch (_) {
      return false;
    }
  }

  static Timer startWatchdog({
    required Duration period,
    required Future<void> Function() onExpired,
  }) {
    return Timer.periodic(period, (_) async {
      if (await isExpired()) {
        await onExpired();
      }
    });
  }
}


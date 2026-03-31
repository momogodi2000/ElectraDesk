import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';

const _keyAccentArgb = 'accent_color_argb';

final accentColorProvider =
    StateNotifierProvider<AccentColorNotifier, Color>((ref) {
  return AccentColorNotifier();
});

class AccentColorNotifier extends StateNotifier<Color> {
  AccentColorNotifier() : super(AppTheme.defaultSeedColor) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getInt(_keyAccentArgb);
    final parsed = _parseArgb(stored);
    if (parsed != null) state = parsed;
  }

  Future<void> setAccentColor(Color color) async {
    state = color;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyAccentArgb, color.toARGB32());
  }

  Future<void> reset() async {
    state = AppTheme.defaultSeedColor;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAccentArgb);
  }

  Color? _parseArgb(int? raw) {
    if (raw == null) return null;
    // Accept only valid 32-bit ARGB.
    if (raw < 0x00000000 || raw > 0xFFFFFFFF) return null;
    final c = Color(raw);
    if (c.a == 0) return null;
    return c;
  }
}


import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _keyUseAppKeyboard = 'use_app_keyboard';

final keyboardModeProvider =
    StateNotifierProvider<KeyboardModeNotifier, bool>((ref) {
  return KeyboardModeNotifier();
});

class KeyboardModeNotifier extends StateNotifier<bool> {
  KeyboardModeNotifier() : super(true) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_keyUseAppKeyboard) ?? true;
  }

  Future<void> setUseAppKeyboard(bool use) async {
    state = use;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyUseAppKeyboard, use);
  }
}

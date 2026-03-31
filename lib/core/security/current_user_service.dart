import 'package:shared_preferences/shared_preferences.dart';

class CurrentUserService {
  static const _currentUserIdKey = 'current_user_id';
  static const _currentUserRoleKey = 'current_user_role';

  static Future<int?> userId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_currentUserIdKey);
    } catch (_) {
      return null;
    }
  }

  static Future<String?> role() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_currentUserRoleKey);
    } catch (_) {
      return null;
    }
  }
}


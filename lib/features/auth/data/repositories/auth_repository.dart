import 'package:drift/drift.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/security_service.dart';
import '../../domain/entities/user_entity.dart';

class AuthRepository {
  static const _currentUserIdKey = 'current_user_id';
  final SecurityService _securityService;

  AuthRepository({SecurityService? securityService})
      : _securityService = securityService ?? const SecurityService();


  UserRole _roleFromString(String role) {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return UserRole.admin;
      case 'CAISSIER':
        return UserRole.caissier;
      case 'VENDEUR':
        return UserRole.vendeur;
      case 'COMPTABLE':
        return UserRole.comptable;
      default:
        return UserRole.vendeur;
    }
  }

  Future<UserEntity?> login(String login, String password) async {
    final db = getIt<AppDatabase>();
    final hash = _securityService.hashPassword(password);

    final users = await (db.select(db.users)
          ..where((u) => u.login.equals(login)))
        .get();
    User? user;
    for (final u in users) {
      if (u.passwordHash == hash) {
        user = u;
        break;
      }
    }

    if (user == null) return null;
    final userId = user.id;

    await (db.update(db.users)..where((u) => u.id.equals(userId))).write(
          UsersCompanion(lastLogin: Value(DateTime.now())),
        );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_currentUserIdKey, userId);

    return UserEntity(
      id: user.id,
      employeeId: user.employeeId,
      login: user.login,
      role: _roleFromString(user.role),
      lastLogin: user.lastLogin,
    );
  }

  void logout() {
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove(_currentUserIdKey);
    });
  }

  Future<List<SecurityQuestion>?> getSecurityQuestions(String login) async {
    final db = getIt<AppDatabase>();
    final user = await (db.select(db.users)..where((u) => u.login.equals(login)))
        .getSingleOrNull();
    if (user == null) return null;

    return (db.select(db.securityQuestions)
          ..where((q) => q.userId.equals(user.id)))
        .get();
  }

  Future<bool> verifySecurityQuestionsAndResetPassword({
    required String login,
    required List<String> answers,
    required String newPassword,
  }) async {
    final db = getIt<AppDatabase>();
    return _securityService.verifyAndResetPassword(
      db: db,
      login: login,
      answers: answers,
      newPassword: newPassword,
    );
  }

  static const _passwordResetCodeKey = 'password_reset_code';

  Future<bool> resetPassword({
    required String login,
    required String resetCode,
    required String newPassword,
  }) async {
    final db = getIt<AppDatabase>();
    final settings = await (db.select(db.settings)
          ..where((s) => s.key.equals(_passwordResetCodeKey)))
        .getSingleOrNull();
    final storedCode = settings?.value;
    if (storedCode == null || storedCode.trim().toLowerCase() != resetCode.trim().toLowerCase()) {
      return false;
    }
    final users = await (db.select(db.users)..where((u) => u.login.equals(login))).get();
    if (users.isEmpty) return false;
    final user = users.single;
    final hash = _securityService.hashPassword(newPassword);
    await (db.update(db.users)..where((u) => u.id.equals(user.id)))
        .write(UsersCompanion(passwordHash: Value(hash)));
    return true;
  }

  Future<UserEntity?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_currentUserIdKey);
    if (userId == null) return null;

    final db = getIt<AppDatabase>();
    final user = await (db.select(db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();

    if (user == null) return null;

    return UserEntity(
      id: user.id,
      employeeId: user.employeeId,
      login: user.login,
      role: _roleFromString(user.role),
      lastLogin: user.lastLogin,
    );
  }
}

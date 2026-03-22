import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/user_entity.dart';

class AuthRepository {
  static const _currentUserIdKey = 'current_user_id';

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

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
    final hash = _hashPassword(password);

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

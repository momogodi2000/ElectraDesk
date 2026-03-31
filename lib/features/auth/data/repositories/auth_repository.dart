import 'package:drift/drift.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/network/network_data_access.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/security_service.dart';
import '../../domain/entities/user_entity.dart';
import '../../../../core/observability/posthog_service.dart';

class AuthRepository {
  static const _currentUserIdKey = 'current_user_id';
  static const _currentUserRoleKey = 'current_user_role';
  final SecurityService _securityService;
  final _net = NetworkDataAccess();

  AuthRepository({SecurityService? securityService})
    : _securityService = securityService ?? const SecurityService();

  UserRole _roleFromString(String role) {
    switch (role.toUpperCase()) {
      case 'MASTER':
        return UserRole.master;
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

  UserEntity? _userFromRemote(Map<String, dynamic>? payload) {
    if (payload == null) return null;
    final user = payload['user'];
    if (user is! Map) return null;
    final map = user.map((k, v) => MapEntry(k.toString(), v));
    final id = (map['id'] as num?)?.toInt();
    final employeeId = (map['employeeId'] as num?)?.toInt();
    final login = map['login']?.toString();
    final role = map['role']?.toString();
    if (id == null || employeeId == null || login == null || role == null) {
      return null;
    }
    final lastLoginRaw = map['lastLogin']?.toString();
    return UserEntity(
      id: id,
      employeeId: employeeId,
      login: login,
      role: _roleFromString(role),
      lastLogin: lastLoginRaw == null || lastLoginRaw.isEmpty
          ? null
          : DateTime.tryParse(lastLoginRaw),
    );
  }

  Future<UserEntity?> login(String login, String password) async {
    final remoteClient = await _net.client();
    if (remoteClient != null) {
      try {
        final payload = await remoteClient.postJson('/api/v1/auth/login', {
          'login': login,
          'password_hash': _securityService.hashPassword(password),
        });
        final remoteUser = _userFromRemote(payload);
        if (remoteUser == null) return null;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt(_currentUserIdKey, remoteUser.id);
        await prefs.setString(_currentUserRoleKey, remoteUser.role.name);
        await PosthogService.capture(
          'login_success',
          userRole: remoteUser.role.name.toUpperCase(),
        );
        return remoteUser;
      } finally {
        remoteClient.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final hash = _securityService.hashPassword(password);

    final users = await (db.select(
      db.users,
    )..where((u) => u.login.equals(login))).get();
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
    await prefs.setString(_currentUserRoleKey, _roleFromString(user.role).name);

    await PosthogService.capture(
      'login_success',
      userRole: user.role.toUpperCase(),
    );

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
      prefs.remove(_currentUserRoleKey);
    });
  }

  Future<List<SecurityQuestion>?> getSecurityQuestions(String login) async {
    final remoteClient = await _net.client();
    if (remoteClient != null) {
      try {
        final payload = await remoteClient.getObject(
          '/api/v1/auth/security-questions',
          query: {'login': login},
        );
        if (payload == null) return null;
        final items = payload['items'];
        if (items is! List) return null;
        return items.whereType<Map>().map((row) {
          final map = row.map((k, v) => MapEntry(k.toString(), v));
          return SecurityQuestion(
            id: (map['id'] as num?)?.toInt() ?? 0,
            userId: (map['userId'] as num?)?.toInt() ?? 0,
            question: map['question']?.toString() ?? '',
            answer: '',
          );
        }).toList();
      } finally {
        remoteClient.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final user = await (db.select(
      db.users,
    )..where((u) => u.login.equals(login))).getSingleOrNull();
    if (user == null) return null;

    return (db.select(
      db.securityQuestions,
    )..where((q) => q.userId.equals(user.id))).get();
  }

  Future<bool> verifySecurityQuestionsAndResetPassword({
    required String login,
    required List<String> answers,
    required String newPassword,
  }) async {
    final remoteClient = await _net.client();
    if (remoteClient != null) {
      try {
        final result = await remoteClient
            .postJson('/api/v1/auth/reset-with-questions', {
              'login': login,
              'hashed_answers': answers
                  .map(_securityService.hashSecurityAnswer)
                  .toList(),
              'new_password_hash': _securityService.hashPassword(newPassword),
            });
        return result?['ok'] == true;
      } finally {
        remoteClient.dispose();
      }
    }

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
    final remoteClient = await _net.client();
    if (remoteClient != null) {
      try {
        final result = await remoteClient
            .postJson('/api/v1/auth/reset-with-code', {
              'login': login,
              'reset_code': resetCode,
              'new_password_hash': _securityService.hashPassword(newPassword),
            });
        return result?['ok'] == true;
      } finally {
        remoteClient.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final settings = await (db.select(
      db.settings,
    )..where((s) => s.key.equals(_passwordResetCodeKey))).getSingleOrNull();
    final storedCode = settings?.value;
    if (storedCode == null ||
        storedCode.trim().toLowerCase() != resetCode.trim().toLowerCase()) {
      return false;
    }
    final users = await (db.select(
      db.users,
    )..where((u) => u.login.equals(login))).get();
    if (users.isEmpty) return false;
    final user = users.single;
    final hash = _securityService.hashPassword(newPassword);
    await (db.update(db.users)..where((u) => u.id.equals(user.id))).write(
      UsersCompanion(passwordHash: Value(hash)),
    );
    return true;
  }

  Future<UserEntity?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getInt(_currentUserIdKey);
    if (userId == null) return null;

    final remoteClient = await _net.client();
    if (remoteClient != null) {
      try {
        final payload = await remoteClient.getObject(
          '/api/v1/auth/user/$userId',
        );
        return _userFromRemote(payload);
      } finally {
        remoteClient.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final user = await (db.select(
      db.users,
    )..where((u) => u.id.equals(userId))).getSingleOrNull();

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

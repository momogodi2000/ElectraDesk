import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class UserAdminRow {
  const UserAdminRow({
    required this.id,
    required this.login,
    required this.role,
    required this.isActive,
    required this.employeeName,
    required this.employeePosition,
    this.lastLogin,
  });

  final int id;
  final String login;
  final String role;
  final bool isActive;
  final String employeeName;
  final String employeePosition;
  final DateTime? lastLogin;
}

class CreateUserRequest {
  const CreateUserRequest({
    required this.name,
    required this.position,
    required this.login,
    required this.passwordHash,
    required this.role,
    this.phone,
    this.email,
  });

  final String name;
  final String position;
  final String login;
  final String passwordHash;
  final String role;
  final String? phone;
  final String? email;
}

class UpdateUserRequest {
  const UpdateUserRequest({
    required this.userId,
    this.role,
    this.isActive,
    this.passwordHash,
  });

  final int userId;
  final String? role;
  final bool? isActive;
  final String? passwordHash;
}

class UserManagementRepository {
  UserManagementRepository({NetworkDataAccess? net})
      : _net = net ?? NetworkDataAccess();

  final NetworkDataAccess _net;

  Future<List<UserAdminRow>> listUsers() async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        final items = await remote.getItems('/api/v1/users');
        return items.map((m) {
          return UserAdminRow(
            id: (m['id'] as num?)?.toInt() ?? 0,
            login: m['login']?.toString() ?? '',
            role: m['role']?.toString() ?? '',
            isActive: (m['isActive']?.toString() ?? '1') == '1',
            employeeName: m['employeeName']?.toString() ?? '',
            employeePosition: m['employeePosition']?.toString() ?? '',
            lastLogin: m['lastLogin'] == null
                ? null
                : DateTime.tryParse(m['lastLogin'].toString()),
          );
        }).toList();
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final rows = await (db.select(db.users).join([
      innerJoin(db.employees, db.employees.id.equalsExp(db.users.employeeId)),
    ])
          ..orderBy([OrderingTerm.asc(db.users.id)]))
        .get();

    return rows.map((r) {
      final u = r.readTable(db.users);
      final e = r.readTable(db.employees);
      return UserAdminRow(
        id: u.id,
        login: u.login,
        role: u.role,
        isActive: u.isActive == 1,
        employeeName: e.name,
        employeePosition: e.position,
        lastLogin: u.lastLogin,
      );
    }).toList();
  }

  Future<int?> createUser(CreateUserRequest req) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        return await remote.postObject('/api/v1/users', {
          'name': req.name,
          'position': req.position,
          'phone': req.phone,
          'email': req.email,
          'login': req.login,
          'password_hash': req.passwordHash,
          'role': req.role,
        });
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final now = DateTime.now();
    return db.transaction(() async {
      final employeeId = await db.into(db.employees).insert(
            EmployeesCompanion.insert(
              name: req.name,
              phone: req.phone == null || req.phone!.trim().isEmpty
                  ? const Value.absent()
                  : Value(req.phone!.trim()),
              email: req.email == null || req.email!.trim().isEmpty
                  ? const Value.absent()
                  : Value(req.email!.trim()),
              position: req.position,
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final userId = await db.into(db.users).insert(
            UsersCompanion.insert(
              employeeId: employeeId,
              login: req.login.trim(),
              passwordHash: req.passwordHash,
              role: req.role,
              createdAt: now,
              updatedAt: now,
            ),
          );
      return userId;
    });
  }

  Future<bool> updateUser(UpdateUserRequest req) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        return await remote.putObject('/api/v1/users/${req.userId}', {
          if (req.role != null) 'role': req.role,
          if (req.isActive != null) 'is_active': req.isActive! ? 1 : 0,
          if (req.passwordHash != null) 'password_hash': req.passwordHash,
        });
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final companion = UsersCompanion(
      role: req.role == null ? const Value.absent() : Value(req.role!),
      isActive: req.isActive == null
          ? const Value.absent()
          : Value(req.isActive! ? 1 : 0),
      passwordHash: req.passwordHash == null
          ? const Value.absent()
          : Value(req.passwordHash!),
      updatedAt: Value(DateTime.now()),
    );
    final updated = await (db.update(db.users)..where((u) => u.id.equals(req.userId)))
        .write(companion);
    return updated > 0;
  }

  Future<bool> deleteUser(int userId) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        return await remote.deleteObject('/api/v1/users/$userId');
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    // Cascade is not configured; delete user first then employee.
    final user = await (db.select(db.users)..where((u) => u.id.equals(userId)))
        .getSingleOrNull();
    if (user == null) return false;
    final deleted = await (db.delete(db.users)..where((u) => u.id.equals(userId))).go();
    if (deleted == 0) return false;
    await (db.delete(db.employees)..where((e) => e.id.equals(user.employeeId))).go();
    return true;
  }
}


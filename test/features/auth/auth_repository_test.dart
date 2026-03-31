import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/data/repositories/auth_repository.dart';
import 'package:electradesk/features/auth/data/services/security_service.dart';
import 'package:electradesk/features/auth/domain/entities/user_entity.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late AuthRepository repo;
  const securityService = SecurityService();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = AuthRepository();

    final now = DateTime.now();
    final empId = await db.into(db.employees).insert(
          EmployeesCompanion.insert(
            name: 'Test User',
            position: 'Admin',
            hireDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    await db.into(db.users).insert(
          UsersCompanion.insert(
            employeeId: empId,
            login: 'admin',
            passwordHash: '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918',
            role: 'ADMIN',
            createdAt: now,
            updatedAt: now,
          ),
        );
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('AuthRepository', () {
    test('login returns null for wrong password', () async {
      final user = await repo.login('admin', 'wrong');
      expect(user, isNull);
    });

    test('login returns null for unknown user', () async {
      final user = await repo.login('unknown', 'admin');
      expect(user, isNull);
    });

    test('login returns UserEntity for correct credentials', () async {
      final user = await repo.login('admin', 'admin');
      expect(user, isNotNull);
      expect(user!.login, 'admin');
      expect(user.role.toString(), contains('admin'));
    });

    test('getCurrentUser returns null when not logged in', () async {
      final current = await repo.getCurrentUser();
      expect(current, isNull);
    });

    test('getCurrentUser returns user after login and logout clears session', () async {
      final logged = await repo.login('admin', 'admin');
      expect(logged, isNotNull);

      final current = await repo.getCurrentUser();
      expect(current, isNotNull);
      expect(current!.login, 'admin');

      repo.logout();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final afterLogout = await repo.getCurrentUser();
      expect(afterLogout, isNull);
    });

    test('maps CAISSIER role to UserRole.caissier', () async {
      final now = DateTime.now();
      final empId = await db.into(db.employees).insert(
            EmployeesCompanion.insert(
              name: 'Cashier User',
              position: 'Cashier',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
      await db.into(db.users).insert(
            UsersCompanion.insert(
              employeeId: empId,
              login: 'cashier',
              passwordHash: securityService.hashPassword('cashier123'),
              role: 'CAISSIER',
              createdAt: now,
              updatedAt: now,
            ),
          );

      final user = await repo.login('cashier', 'cashier123');
      expect(user, isNotNull);
      expect(user!.role, equals(UserRole.caissier));
    });

    test('verifySecurityQuestionsAndResetPassword resets when 2/3 answers are valid', () async {
      final user = await (db.select(db.users)..where((u) => u.login.equals('admin')))
          .getSingle();
      await securityService.saveAdminSecurityQuestions(
        db: db,
        userId: user.id,
        questions: const ['Q1', 'Q2', 'Q3'],
        answers: const ['Paris', 'Blue', 'Pizza'],
      );

      final success = await repo.verifySecurityQuestionsAndResetPassword(
        login: 'admin',
        answers: const ['paris', 'wrong', 'pizza'],
        newPassword: 'newpass123',
      );
      expect(success, isTrue);

      final relogin = await repo.login('admin', 'newpass123');
      expect(relogin, isNotNull);
    });

    test('resetPassword with reset code works for existing user', () async {
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'password_reset_code',
              value: 'RESET-123',
            ),
          );

      final fail = await repo.resetPassword(
        login: 'admin',
        resetCode: 'wrong',
        newPassword: 'abc12345',
      );
      expect(fail, isFalse);

      final success = await repo.resetPassword(
        login: 'admin',
        resetCode: 'RESET-123',
        newPassword: 'abc12345',
      );
      expect(success, isTrue);

      final relogin = await repo.login('admin', 'abc12345');
      expect(relogin, isNotNull);
    });
  });
}

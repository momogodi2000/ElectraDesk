import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/lan_server_service.dart';
import 'package:electradesk/core/network/network_config_repository.dart';
import 'package:electradesk/features/auth/data/repositories/auth_repository.dart';
import 'package:electradesk/features/auth/data/services/security_service.dart';
import 'package:electradesk/features/auth/domain/entities/user_entity.dart';

import '../../helpers/test_database.dart';

void main() {
  const securityService = SecurityService();

  group('AuthRepository LAN parity', () {
    test('CLIENT auth flows are executed on MASTER', () async {
      SharedPreferences.setMockInitialValues({});

      final masterDb = await createTestDatabase();
      final clientDb = await createTestDatabase();
      addTearDown(masterDb.close);

      final now = DateTime.now();
      final empId = await masterDb
          .into(masterDb.employees)
          .insert(
            EmployeesCompanion.insert(
              name: 'Remote Admin',
              position: 'Owner',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );
      final adminId = await masterDb
          .into(masterDb.users)
          .insert(
            UsersCompanion.insert(
              employeeId: empId,
              login: 'admin',
              passwordHash: securityService.hashPassword('admin'),
              role: 'ADMIN',
              createdAt: now,
              updatedAt: now,
            ),
          );
      await securityService.saveAdminSecurityQuestions(
        db: masterDb,
        userId: adminId,
        questions: const ['Q1', 'Q2', 'Q3'],
        answers: const ['Paris', 'Blue', 'Pizza'],
      );
      await masterDb
          .into(masterDb.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'password_reset_code',
              value: 'RESET-123',
            ),
          );

      final server = LanServerService(masterDb);
      await server.start(
        bindHost: '127.0.0.1',
        bindPort: 0,
        sharedToken: 'auth-lan-token',
      );
      addTearDown(server.stop);

      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(key: 'network_mode', value: 'CLIENT'),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(key: 'master_ip', value: '127.0.0.1'),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'master_port',
              value: '${server.port!}',
            ),
          );
      await clientDb
          .into(clientDb.settings)
          .insert(
            SettingsCompanion.insert(
              key: 'shared_token',
              value: 'auth-lan-token',
            ),
          );

      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      getIt.registerSingleton<AppDatabase>(
        clientDb,
        dispose: (db) => db.close(),
      );
      getIt.registerSingleton<NetworkConfigRepository>(
        NetworkConfigRepository(clientDb),
      );

      final repo = AuthRepository();

      final wrongLogin = await repo.login('admin', 'wrong');
      expect(wrongLogin, isNull);

      final user = await repo.login('admin', 'admin');
      expect(user, isNotNull);
      expect(user!.role, UserRole.admin);

      final current = await repo.getCurrentUser();
      expect(current, isNotNull);
      expect(current!.login, 'admin');

      final questions = await repo.getSecurityQuestions('admin');
      expect(questions, isNotNull);
      expect(questions!.length, 3);
      expect(questions.every((q) => q.answer.isEmpty), isTrue);

      final securityReset = await repo.verifySecurityQuestionsAndResetPassword(
        login: 'admin',
        answers: const ['paris', 'wrong', 'pizza'],
        newPassword: 'new-pass-123',
      );
      expect(securityReset, isTrue);

      final reloginAfterSecurity = await repo.login('admin', 'new-pass-123');
      expect(reloginAfterSecurity, isNotNull);

      final codeResetFail = await repo.resetPassword(
        login: 'admin',
        resetCode: 'BAD',
        newPassword: 'code-pass-1',
      );
      expect(codeResetFail, isFalse);

      final codeResetSuccess = await repo.resetPassword(
        login: 'admin',
        resetCode: 'RESET-123',
        newPassword: 'code-pass-1',
      );
      expect(codeResetSuccess, isTrue);

      final reloginAfterCode = await repo.login('admin', 'code-pass-1');
      expect(reloginAfterCode, isNotNull);

      final localUsers = await clientDb.select(clientDb.users).get();
      expect(localUsers, isEmpty);

      if (getIt.isRegistered<NetworkConfigRepository>()) {
        getIt.unregister<NetworkConfigRepository>();
      }
      if (getIt.isRegistered<AppDatabase>()) {
        await getIt<AppDatabase>().close();
        getIt.unregister<AppDatabase>();
      }
    });
  });
}

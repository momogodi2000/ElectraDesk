import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/data/repositories/auth_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late AuthRepository repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = AuthRepository();

    // Seed employee and user for login tests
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
            passwordHash: '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918', // sha256 of 'admin'
            role: 'ADMIN',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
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
  });
}

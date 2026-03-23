import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/audit/audit_service.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AuditService service;
  int userId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    service = AuditService();

    final now = DateTime.now();
    final empId = await db.into(db.employees).insert(
          EmployeesCompanion.insert(
            name: 'Test',
            position: 'Admin',
            hireDate: now,
            createdAt: now,
            updatedAt: now,
          ),
        );
    userId = await db.into(db.users).insert(
          UsersCompanion.insert(
            employeeId: empId,
            login: 'test',
            passwordHash: 'hash',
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

  group('AuditService', () {
    test('log inserts audit entry', () async {
      await service.log(
        userId: userId,
        action: 'LOGIN',
        entityType: 'User',
        entityId: '$userId',
        details: 'Successful login',
      );
      final logs = await db.select(db.auditLog).get();
      expect(logs.length, 1);
      expect(logs.first.action, 'LOGIN');
      expect(logs.first.entityType, 'User');
      expect(logs.first.entityId, '$userId');
      expect(logs.first.details, 'Successful login');
    });

    test('log with minimal fields', () async {
      await service.log(
        userId: userId,
        action: 'LOGOUT',
        entityType: 'Session',
      );
      final logs = await db.select(db.auditLog).get();
      expect(logs.length, 1);
      expect(logs.first.action, 'LOGOUT');
      expect(logs.first.entityId, isNull);
      expect(logs.first.details, isNull);
    });
  });
}

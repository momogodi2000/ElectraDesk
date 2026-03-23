import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/accounting/data/sales_report_service.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late SalesReportService service;
  int userId = 0;
  int clientId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    service = SalesReportService();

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
    clientId = await db.into(db.clients).insert(
          ClientsCompanion.insert(
            name: 'Client',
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

  group('SalesReportService', () {
    test('buildReportPdf returns document with sales', () async {
      await db.into(db.sales).insert(
            SalesCompanion.insert(
              invoiceNumber: 'INV-001',
              clientId: Value(clientId),
              userId: userId,
              totalTtc: 15000,
              totalHt: 12500,
              tvaAmount: 2500,
              paymentMode: 'espèces',
              status: 'payee',
              createdAt: DateTime(2025, 3, 15),
            ),
          );

      final pdf = await service.buildReportPdf(
        DateTime(2025, 3, 1),
        DateTime(2025, 3, 31),
      );
      final bytes = await pdf.save();
      expect(bytes.isNotEmpty, isTrue);
    });

    test('buildReportPdf returns document when no sales', () async {
      final pdf = await service.buildReportPdf(
        DateTime(2020, 1, 1),
        DateTime(2020, 1, 31),
      );
      final bytes = await pdf.save();
      expect(bytes.isNotEmpty, isTrue);
    });
  });
}

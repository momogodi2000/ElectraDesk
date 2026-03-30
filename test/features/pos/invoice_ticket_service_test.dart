import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/features/pos/services/invoice_ticket_service.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late InvoiceTicketService service;

  setUp(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    service = InvoiceTicketService();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('InvoiceTicketService', () {
    test('buildInvoicePdf returns a non-empty document', () async {
      final items = [
        PosCartItem(
          productId: 1,
          ref: 'REF001',
          designation: 'Produit test',
          unitPrice: 10000,
          qty: 2,
        ),
      ];
      final pdf = await service.buildInvoicePdf(
        invoiceNumber: 'FAC-20250322-0001',
        totalTtc: 23850,
        totalHt: 20000,
        tvaAmount: 3850,
        paymentMode: 'especes',
        userName: 'Admin',
        items: items,
        createdAt: DateTime(2025, 3, 22, 14, 30),
        format: TicketPrintFormat.thermal,
      );
      expect(pdf, isNotNull);
      final bytes = await pdf.save();
      expect(bytes.length, greaterThan(100));
      expect(bytes[0], 0x25);
      expect(bytes[1], 0x50);
      expect(bytes[2], 0x44);
      expect(bytes[3], 0x46);
    });

    test('buildInvoicePdf works with empty items list', () async {
      final pdf = await service.buildInvoicePdf(
        invoiceNumber: 'FAC-20250322-0002',
        totalTtc: 0,
        totalHt: 0,
        tvaAmount: 0,
        paymentMode: 'especes',
        userName: 'Admin',
        items: [],
        createdAt: DateTime.now(),
        format: TicketPrintFormat.a4,
      );
      expect(pdf, isNotNull);
      final bytes = await pdf.save();
      expect(bytes.length, greaterThan(50));
    });

    test('buildInvoicePdf supports A4 format', () async {
      final items = [
        PosCartItem(
          productId: 1,
          ref: 'REF001',
          designation: 'Laptop',
          unitPrice: 450000,
          qty: 1,
        ),
      ];
      final bytes = await service.buildInvoicePdfBytes(
        invoiceNumber: 'FAC-20250322-0003',
        totalTtc: 450000,
        totalHt: 377358.49,
        tvaAmount: 72641.51,
        paymentMode: 'virement',
        userName: 'Admin',
        items: items,
        createdAt: DateTime.now(),
        format: TicketPrintFormat.a4,
      );
      expect(bytes.length, greaterThan(100));
      expect(bytes[0], 0x25);
      expect(bytes[1], 0x50);
      expect(bytes[2], 0x44);
      expect(bytes[3], 0x46);
    });
  });
}

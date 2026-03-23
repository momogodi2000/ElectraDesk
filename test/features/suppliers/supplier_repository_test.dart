import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/suppliers/data/supplier_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late SupplierRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = SupplierRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('SupplierRepository', () {
    test('getAllSuppliers returns empty initially', () async {
      final list = await repo.getAllSuppliers();
      expect(list, isEmpty);
    });

    test('insertSupplier and getAllSuppliers', () async {
      final now = DateTime.now();
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'Fournisseur A',
        phone: const Value('123456'),
        email: const Value('a@test.com'),
        createdAt: now,
        updatedAt: now,
      ));
      final list = await repo.getAllSuppliers();
      expect(list.length, 1);
      expect(list.first.name, 'Fournisseur A');
      expect(list.first.phone, '123456');
    });

    test('getSupplierById returns supplier when exists', () async {
      final now = DateTime.now();
      final id = await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'Supplier B',
        createdAt: now,
        updatedAt: now,
      ));
      final s = await repo.getSupplierById(id);
      expect(s, isNotNull);
      expect(s!.name, 'Supplier B');
    });

    test('getSupplierById returns null when not found', () async {
      final s = await repo.getSupplierById(99999);
      expect(s, isNull);
    });

    test('searchSuppliers with empty query returns all', () async {
      final now = DateTime.now();
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'X',
        createdAt: now,
        updatedAt: now,
      ));
      final list = await repo.searchSuppliers('');
      expect(list.length, 1);
    });

    test('searchSuppliers filters by name', () async {
      final now = DateTime.now();
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'Alpha Corp',
        createdAt: now,
        updatedAt: now,
      ));
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'Beta Inc',
        createdAt: now,
        updatedAt: now,
      ));
      final found = await repo.searchSuppliers('Alpha');
      expect(found.length, 1);
      expect(found.first.name, 'Alpha Corp');
    });

    test('searchSuppliers filters by phone', () async {
      final now = DateTime.now();
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'PhoneSup',
        phone: const Value('0654321'),
        createdAt: now,
        updatedAt: now,
      ));
      final found = await repo.searchSuppliers('0654');
      expect(found.length, 1);
    });

    test('searchSuppliers filters by email', () async {
      final now = DateTime.now();
      await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'EmailSup',
        email: const Value('contact@test.com'),
        createdAt: now,
        updatedAt: now,
      ));
      final found = await repo.searchSuppliers('contact@');
      expect(found.length, 1);
    });

    test('updateSupplier', () async {
      final now = DateTime.now();
      final id = await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'Old Name',
        createdAt: now,
        updatedAt: now,
      ));
      final list = await repo.getAllSuppliers();
      await repo.updateSupplier(
        list.first.copyWith(name: 'New Name'),
      );
      final updated = await repo.getSupplierById(id);
      expect(updated!.name, 'New Name');
    });

    test('deleteSupplier removes supplier', () async {
      final now = DateTime.now();
      final id = await repo.insertSupplier(SuppliersCompanion.insert(
        name: 'ToDelete',
        createdAt: now,
        updatedAt: now,
      ));
      await repo.deleteSupplier(id);
      final s = await repo.getSupplierById(id);
      expect(s, isNull);
    });
  });
}

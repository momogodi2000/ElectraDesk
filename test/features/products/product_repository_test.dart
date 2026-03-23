import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ProductRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = ProductRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  Future<int> insertProduct({
    required String ref,
    required String designation,
    required String brand,
    String model = 'M1',
    double purchasePriceHt = 1000,
    double salePriceTtc = 1500,
    double marginPct = 33,
    int qtyStock = 10,
    int thresholdAlert = 5,
  }) async {
    final now = DateTime.now();
    return db.into(db.products).insert(
          ProductsCompanion.insert(
            ref: ref,
            designation: designation,
            brand: brand,
            model: model,
            purchasePriceHt: purchasePriceHt,
            salePriceTtc: salePriceTtc,
            marginPct: marginPct,
            qtyStock: qtyStock,
            thresholdAlert: thresholdAlert,
            entryDate: now,
            status: 'actif',
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  group('ProductRepository', () {
    test('getAllProducts returns empty initially', () async {
      final list = await repo.getAllProducts();
      expect(list, isEmpty);
    });

    test('insertProduct and getAllProducts', () async {
      await insertProduct(
        ref: 'REF00001',
        designation: 'Phone X',
        brand: 'BrandA',
      );
      final list = await repo.getAllProducts();
      expect(list.length, 1);
      expect(list.first.designation, 'Phone X');
      expect(list.first.brand, 'BrandA');
    });

    test('getProductById returns product when exists', () async {
      final id = await insertProduct(
        ref: 'REF00002',
        designation: 'Laptop Y',
        brand: 'BrandB',
      );
      final p = await repo.getProductById(id);
      expect(p, isNotNull);
      expect(p!.designation, 'Laptop Y');
    });

    test('getProductById returns null when not found', () async {
      final p = await repo.getProductById(99999);
      expect(p, isNull);
    });

    test('searchProductsSql with empty query returns actif products', () async {
      await insertProduct(ref: 'REF00003', designation: 'Item', brand: 'B');
      final list = await repo.searchProductsSql('');
      expect(list.length, 1);
    });

    test('searchProductsSql filters by designation', () async {
      await insertProduct(ref: 'REF00004', designation: 'iPhone', brand: 'Apple');
      await insertProduct(ref: 'REF00005', designation: 'Galaxy', brand: 'Samsung');
      final list = await repo.searchProductsSql('iPhone');
      expect(list.length, 1);
      expect(list.first.designation, 'iPhone');
    });

    test('searchProductsSql filters by brand', () async {
      await insertProduct(ref: 'REF00006', designation: 'X', brand: 'Apple');
      await insertProduct(ref: 'REF00007', designation: 'Y', brand: 'Samsung');
      final list = await repo.searchProductsSql('Apple');
      expect(list.length, 1);
      expect(list.first.brand, 'Apple');
    });

    test('searchProductsSql filters by ref', () async {
      await insertProduct(ref: 'REF00008', designation: 'Prod', brand: 'B');
      final list = await repo.searchProductsSql('REF00008');
      expect(list.length, 1);
      expect(list.first.ref, 'REF00008');
    });

    test('searchProducts with empty query returns all', () async {
      await insertProduct(ref: 'REF00009', designation: 'A', brand: 'B');
      final list = await repo.searchProducts('');
      expect(list.length, 1);
    });

    test('getProductsPage paginates', () async {
      for (var i = 0; i < 5; i++) {
        await insertProduct(
          ref: 'REF${i.toString().padLeft(5, '0')}',
          designation: 'P$i',
          brand: 'B',
        );
      }
      final page = await repo.getProductsPage(1, 2);
      expect(page.length, 2);
      final first = await repo.getProductsPage(0, 2);
      expect(first.length, 2);
    });

    test('getProductsByCategory filters', () async {
      final cats = await repo.getCategories();
      expect(cats, isNotEmpty);
      final catId = cats.first.id;
      final id = await insertProduct(
        ref: 'REF00010',
        designation: 'Categorized',
        brand: 'B',
      );
      await (db.update(db.products)..where((p) => p.id.equals(id)))
          .write(ProductsCompanion(categoryId: Value(catId)));
      final byCat = await repo.getProductsByCategory(catId);
      expect(byCat.length, 1);
    });

    test('updateProduct', () async {
      final id = await insertProduct(ref: 'REF00011', designation: 'Old', brand: 'B');
      final list = await repo.getAllProducts();
      final p = list.first;
      await repo.updateProduct(
        p.copyWith(designation: 'Updated', salePriceTtc: 2000),
      );
      final updated = await repo.getProductById(id);
      expect(updated!.designation, 'Updated');
      expect(updated.salePriceTtc, 2000);
    });

    test('deleteProduct removes product', () async {
      final id = await insertProduct(ref: 'REF00012', designation: 'ToDelete', brand: 'B');
      await repo.deleteProduct(id);
      final p = await repo.getProductById(id);
      expect(p, isNull);
    });

    test('generateProductRef increments', () async {
      await insertProduct(ref: 'REF00001', designation: 'A', brand: 'B');
      final ref = await repo.generateProductRef();
      expect(ref, 'REF00002');
    });

    test('getCategories returns seeded categories', () async {
      final cats = await repo.getCategories();
      expect(cats, isNotEmpty);
      expect(cats.any((c) => c.name.contains('Téléphones')), isTrue);
    });
  });
}

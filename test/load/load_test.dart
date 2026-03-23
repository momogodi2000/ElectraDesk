import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/accounting/data/sales_export_service.dart';

/// Load tests with large volumes to verify performance.
/// Run with: flutter test test/load/load_test.dart
void main() {
  late AppDatabase db;
  late String dbPath;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    dbPath = '${(await Directory.systemTemp.createTemp('load_test')).path}/load_test.db';
    db = AppDatabase(path: dbPath);
    if (getIt.isRegistered<AppDatabase>()) {
      getIt.unregister<AppDatabase>();
    }
    getIt.registerSingleton<AppDatabase>(db, dispose: (_) {});
  });

  tearDownAll(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await db.close();
      getIt.unregister<AppDatabase>();
    }
    await File(dbPath).delete().catchError((_) {});
  });

  group('Load tests', () {
    test('Insert 500 products - measure time', () async {
      final stopwatch = Stopwatch()..start();
      for (var i = 0; i < 500; i++) {
        await db.into(db.products).insert(
          db.products.companion.insert(
            ref: 'REF${i.toString().padLeft(5, '0')}',
            designation: 'Product $i',
            brand: 'Brand ${i % 10}',
            model: 'M$i',
            purchasePriceHt: 1000.0 + i,
            salePriceTtc: 1500.0 + i,
            marginPct: 33.0,
            qtyStock: 10 + (i % 50),
            thresholdAlert: 5,
            entryDate: DateTime.now(),
            status: 'actif',
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
      }
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(15000),
          reason: '500 product inserts should complete in < 15s');
    });

    test('Search products (SQL) with 500 products - measure time', () async {
      final productRepo = ProductRepository();
      final stopwatch = Stopwatch()..start();
      final results = await productRepo.searchProductsSql('Brand', limit: 100);
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(500),
          reason: 'Product search should complete in < 500ms');
      expect(results.length, greaterThan(0));
    });

    test('Get products page (pagination) - measure time', () async {
      final productRepo = ProductRepository();
      final stopwatch = Stopwatch()..start();
      final page = await productRepo.getProductsPage(0, 50);
      stopwatch.stop();

      expect(stopwatch.elapsedMilliseconds, lessThan(200),
          reason: 'Get products page should complete in < 200ms');
      expect(page.length, lessThanOrEqualTo(50));
    });
  });
}

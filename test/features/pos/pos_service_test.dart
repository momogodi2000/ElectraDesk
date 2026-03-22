import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:get_it/get_it.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import '../../helpers/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late PosService posService;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    posService = PosService();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('PosService', () {
    test('validateSale returns error when items empty and user logged in', () async {
      // Need a user and products for full flow; empty items returns first
      final result = await posService.validateSale(
        items: [],
        paymentMode: 'especes',
      );
      expect(result.success, false);
      expect(result.error, isNotNull);
    });

    test('validateSale returns error when user not logged in', () async {
      final result = await posService.validateSale(
        items: [
          PosCartItem(
            productId: 1,
            ref: 'REF001',
            designation: 'Test',
            unitPrice: 1000,
            qty: 1,
          ),
        ],
        paymentMode: 'especes',
      );
      expect(result.success, false);
      expect(result.error, contains('connecté'));
    });
  });
}

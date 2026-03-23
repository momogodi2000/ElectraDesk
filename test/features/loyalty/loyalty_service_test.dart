import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/loyalty/data/loyalty_service.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late LoyaltyService service;
  int clientId = 0;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    service = LoyaltyService();

    final now = DateTime.now();
    clientId = await db.into(db.clients).insert(
          ClientsCompanion.insert(
            name: 'Client Loyalty',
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

  group('LoyaltyService', () {
    test('pointsToEarn calculates correctly', () async {
      final points = await service.pointsToEarn(5000);
      expect(points, 5);
    });

    test('maxDiscountFromPoints calculates correctly', () async {
      final discount = await service.maxDiscountFromPoints(10);
      expect(discount, 1000);
    });

    test('earnPoints adds transaction and updates client', () async {
      await service.earnPoints(
        clientId: clientId,
        points: 10,
        amount: 10000,
        saleId: 1,
      );
      final client = await (db.select(db.clients)
            ..where((c) => c.id.equals(clientId)))
          .getSingle();
      expect(client.loyaltyPoints, 10);
      final tx = await service.getClientHistory(clientId);
      expect(tx.length, 1);
      expect(tx.first.type, 'earn');
      expect(tx.first.points, 10);
    });

    test('redeemPoints returns false when client not found', () async {
      final ok = await service.redeemPoints(
        clientId: 99999,
        points: 10,
        discountAmount: 1000,
      );
      expect(ok, isFalse);
    });

    test('redeemPoints returns false when client has insufficient points',
        () async {
      final ok = await service.redeemPoints(
        clientId: clientId,
        points: 100,
        discountAmount: 10000,
      );
      expect(ok, isFalse);
    });

    test('redeemPoints deducts when client has enough', () async {
      await (db.update(db.clients)..where((c) => c.id.equals(clientId)))
          .write(ClientsCompanion(loyaltyPoints: Value(50)));
      final ok = await service.redeemPoints(
        clientId: clientId,
        points: 20,
        discountAmount: 2000,
      );
      expect(ok, isTrue);
      final client = await (db.select(db.clients)
            ..where((c) => c.id.equals(clientId)))
          .getSingle();
      expect(client.loyaltyPoints, 30);
    });

    test('getClientHistory returns empty initially', () async {
      final history = await service.getClientHistory(clientId);
      expect(history, isEmpty);
    });
  });
}

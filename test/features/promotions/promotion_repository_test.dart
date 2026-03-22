import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late PromotionRepository repo;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
    db = await createTestDatabase();
    getIt.registerSingleton<AppDatabase>(db, dispose: (d) => d.close());
    repo = PromotionRepository();
  });

  tearDown(() async {
    if (getIt.isRegistered<AppDatabase>()) {
      await getIt<AppDatabase>().close();
      getIt.unregister<AppDatabase>();
    }
  });

  group('PromotionRepository', () {
    test('getAllPromotions returns empty initially', () async {
      final list = await repo.getAllPromotions();
      expect(list, isEmpty);
    });

    test('insert and getAllPromotions', () async {
      final now = DateTime.now();
      final end = now.add(const Duration(days: 30));
      await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'PROMO10',
        type: 'pct',
        value: 10,
        startDate: now,
        endDate: end,
        active: const Value(1),
        createdAt: now,
      ));
      final list = await repo.getAllPromotions();
      expect(list.length, 1);
      expect(list.first.code, 'PROMO10');
      expect(list.first.type, 'pct');
      expect(list.first.value, 10);
    });

    test('getActivePromotions filters by date and active status', () async {
      final now = DateTime.now();
      await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'ACTIVE',
        type: 'pct',
        value: 5,
        startDate: now.subtract(const Duration(days: 1)),
        endDate: now.add(const Duration(days: 30)),
        active: const Value(1),
        createdAt: now,
      ));
      await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'EXPIRED',
        type: 'pct',
        value: 5,
        startDate: now.subtract(const Duration(days: 60)),
        endDate: now.subtract(const Duration(days: 1)),
        active: const Value(1),
        createdAt: now,
      ));
      await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'INACTIVE',
        type: 'pct',
        value: 5,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        active: const Value(0),
        createdAt: now,
      ));
      final active = await repo.getActivePromotions();
      expect(active.length, 1);
      expect(active.first.code, 'ACTIVE');
    });

    test('getByCode returns matching active promotion', () async {
      final now = DateTime.now();
      await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'SAVE20',
        type: 'fixed',
        value: 2000,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        active: const Value(1),
        createdAt: now,
      ));
      final p = await repo.getByCode('save20');
      expect(p, isNotNull);
      expect(p!.code.toLowerCase(), 'save20');
      expect(p.type, 'fixed');
      expect(p.value, 2000);
    });

    test('getByCode returns null for invalid code', () async {
      final p = await repo.getByCode('INVALID');
      expect(p, isNull);
    });

    test('updatePromotion and deletePromotion', () async {
      final now = DateTime.now();
      final id = await repo.insertPromotion(PromotionsCompanion.insert(
        code: 'OLD',
        type: 'pct',
        value: 5,
        startDate: now,
        endDate: now.add(const Duration(days: 30)),
        active: const Value(1),
        createdAt: now,
      ));
      final list = await repo.getAllPromotions();
      final promo = list.first;
      await repo.updatePromotion(promo.copyWith(code: 'UPDATED', value: 15));
      final updated = await repo.getAllPromotions();
      expect(updated.first.code, 'UPDATED');
      expect(updated.first.value, 15);
      await repo.deletePromotion(id);
      final afterDelete = await repo.getAllPromotions();
      expect(afterDelete, isEmpty);
    });
  });
}

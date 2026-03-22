import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

class PromotionRepository {
  final _db = getIt<AppDatabase>();

  Future<List<Promotion>> getAllPromotions() =>
      _db.select(_db.promotions).get();

  Future<List<Promotion>> getActivePromotions() async {
    final now = DateTime.now();
    final all = await _db.select(_db.promotions).get();
    return all.where((p) {
      return p.active == 1 &&
          (p.startDate.isBefore(now) || p.startDate.isAtSameMomentAs(now)) &&
          p.endDate.isAfter(now);
    }).toList();
  }

  Future<Promotion?> getByCode(String code) async {
    final all = await _db.select(_db.promotions).get();
    final now = DateTime.now();
    final matches = all.where((p) {
      return p.code.toLowerCase() == code.toLowerCase() &&
          p.active == 1 &&
          (p.startDate.isBefore(now) || p.startDate.isAtSameMomentAs(now)) &&
          p.endDate.isAfter(now);
    });
    return matches.isEmpty ? null : matches.first;
  }

  Future<int> insertPromotion(PromotionsCompanion promo) =>
      _db.into(_db.promotions).insert(promo);

  Future<void> updatePromotion(Promotion p) =>
      _db.update(_db.promotions).replace(p);

  Future<void> deletePromotion(int id) =>
      (_db.delete(_db.promotions)..where((x) => x.id.equals(id))).go();
}

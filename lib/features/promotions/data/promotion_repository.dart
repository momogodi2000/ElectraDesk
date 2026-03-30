import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';

class PromotionRepository {
  final _db = getIt<AppDatabase>();
  final _net = NetworkDataAccess();

  Future<List<Promotion>> getAllPromotions() async {
    final client = await _net.client();
    if (client == null) return _db.select(_db.promotions).get();
    try {
      final items = await client.getItems('/api/v1/promotions');
      return items.map(Promotion.fromJson).toList();
    } finally {
      client.dispose();
    }
  }

  Future<List<Promotion>> getActivePromotions() async {
    final now = DateTime.now();
    final all = await getAllPromotions();
    return all.where((p) {
      return p.active == 1 &&
          (p.startDate.isBefore(now) || p.startDate.isAtSameMomentAs(now)) &&
          p.endDate.isAfter(now);
    }).toList();
  }

  Future<Promotion?> getByCode(String code) async {
    final all = await getAllPromotions();
    final now = DateTime.now();
    for (final p in all) {
      if (p.code.toLowerCase() == code.toLowerCase() &&
          p.active == 1 &&
          (p.startDate.isBefore(now) || p.startDate.isAtSameMomentAs(now)) &&
          p.endDate.isAfter(now)) {
        return p;
      }
    }
    return null;
  }

  Future<int> insertPromotion(PromotionsCompanion promo) async {
    final client = await _net.client();
    if (client == null) return _db.into(_db.promotions).insert(promo);
    try {
      final id = await client.postObject('/api/v1/promotions', {
        'code': promo.code.value,
        'type': promo.type.value,
        'value': promo.value.value,
        'startDate': promo.startDate.value.toIso8601String(),
        'endDate': promo.endDate.value.toIso8601String(),
        'active': promo.active.present ? promo.active.value : 1,
        'createdAt': promo.createdAt.value.toIso8601String(),
      });
      return id ?? 0;
    } finally {
      client.dispose();
    }
  }

  Future<void> updatePromotion(Promotion p) async {
    final client = await _net.client();
    if (client == null) {
      await _db.update(_db.promotions).replace(p);
      return;
    }
    try {
      await client.putObject('/api/v1/promotions/${p.id}', p.toJson());
    } finally {
      client.dispose();
    }
  }

  Future<void> deletePromotion(int id) async {
    final client = await _net.client();
    if (client == null) {
      await (_db.delete(_db.promotions)..where((x) => x.id.equals(id))).go();
      return;
    }
    try {
      await client.deleteObject('/api/v1/promotions/$id');
    } finally {
      client.dispose();
    }
  }
}

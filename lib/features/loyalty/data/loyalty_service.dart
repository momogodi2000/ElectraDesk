import 'package:drift/drift.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';

/// Loyalty points: earn on sales, redeem for discount
class LoyaltyService {
  final _db = getIt<AppDatabase>();

  /// Points earned per 1000 FCFA (from settings, default 1)
  Future<int> _pointsPer1000() async {
    final s = await _getSetting('loyalty_points_per_1000');
    return int.tryParse(s ?? '1') ?? 1;
  }

  /// 1 point = X FCFA discount (from settings, default 100)
  Future<double> _fcfaPerPoint() async {
    final s = await _getSetting('loyalty_fcfa_per_point');
    return double.tryParse(s ?? '100') ?? 100;
  }

  Future<String?> _getSetting(String key) async {
    final rows = await (_db.select(_db.settings)..where((s) => s.key.equals(key))).get();
    return rows.isEmpty ? null : rows.first.value;
  }

  /// Calculate points to earn for a given amount TTC
  Future<int> pointsToEarn(double amountTtc) async {
    final per1000 = await _pointsPer1000();
    return (amountTtc / 1000 * per1000).floor();
  }

  /// Calculate max discount from points
  Future<double> maxDiscountFromPoints(int points) async {
    final fcfaPerPoint = await _fcfaPerPoint();
    return points * fcfaPerPoint;
  }

  /// Earn points for a client after a sale
  Future<void> earnPoints({
    required int clientId,
    required int points,
    required double amount,
    required int saleId,
  }) async {
    await _db.into(_db.loyaltyTransactions).insert(
          LoyaltyTransactionsCompanion.insert(
            clientId: clientId,
            type: 'earn',
            points: points,
            amount: Value(amount),
            saleId: Value(saleId),
            createdAt: DateTime.now(),
          ),
        );
    final client = await (_db.select(_db.clients)..where((c) => c.id.equals(clientId))).getSingleOrNull();
    if (client != null) {
      await (_db.update(_db.clients)..where((c) => c.id.equals(clientId))).write(
            ClientsCompanion(
              loyaltyPoints: Value(client.loyaltyPoints + points),
            ),
          );
    }
  }

  /// Redeem points for discount
  Future<bool> redeemPoints({
    required int clientId,
    required int points,
    required double discountAmount,
  }) async {
    final client = await (_db.select(_db.clients)..where((c) => c.id.equals(clientId))).getSingleOrNull();
    if (client == null || client.loyaltyPoints < points) return false;
    await _db.into(_db.loyaltyTransactions).insert(
          LoyaltyTransactionsCompanion.insert(
            clientId: clientId,
            type: 'redeem',
            points: -points,
            amount: Value(discountAmount),
            saleId: const Value.absent(),
            createdAt: DateTime.now(),
          ),
        );
    await (_db.update(_db.clients)..where((c) => c.id.equals(clientId))).write(
          ClientsCompanion(
            loyaltyPoints: Value(client.loyaltyPoints - points),
          ),
        );
    return true;
  }

  Future<List<LoyaltyTransaction>> getClientHistory(int clientId) =>
      (_db.select(_db.loyaltyTransactions)..where((t) => t.clientId.equals(clientId)))
          .get();
}

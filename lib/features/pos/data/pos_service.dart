import 'package:drift/drift.dart';
import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/audit/audit_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PosCartItem {
  PosCartItem({
    required this.productId,
    required this.ref,
    required this.designation,
    required this.unitPrice,
    required this.qty,
  });
  final int productId;
  final String ref;
  final String designation;
  final double unitPrice;
  int qty;

  double get total => unitPrice * qty;
}

class PosService {
  static const _currentUserIdKey = 'current_user_id';
  static const _invoiceSequenceKey = 'invoice_sequence';

  final _db = getIt<AppDatabase>();
  final _audit = AuditService();

  /// A single payment line for split payments.
  /// Amount is TTC amount for this mode.
  static ({String mode, double amount}) paymentLine({
    required String mode,
    required double amount,
  }) => (mode: mode, amount: amount);

  Future<int?> _getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_currentUserIdKey);
  }

  Future<String> _nextInvoiceNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final seq = prefs.getInt(_invoiceSequenceKey) ?? 0;
    final next = seq + 1;
    await prefs.setInt(_invoiceSequenceKey, next);
    final date = DateTime.now();
    return 'FAC-${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}-${next.toString().padLeft(4, '0')}';
  }

  Future<CashSession?> getOpenCashSession() async {
    final sessions = await (_db.select(_db.cashSessions)
          ..where((s) => s.status.equals('open')))
        .get();
    return sessions.isNotEmpty ? sessions.first : null;
  }

  Future<SaleResult> validateSale({
    required List<PosCartItem> items,
    String paymentMode = 'especes',
    List<({String mode, double amount})>? payments,
    DateTime? creditDueDate,
    int? clientId,
    double discountValue = 0,
    String discountType = 'pct',
    double loyaltyDiscountAmount = 0,
  }) async {
    final userId = await _getCurrentUserId();
    if (userId == null) {
      return SaleResult(success: false, error: 'Utilisateur non connecté');
    }

    if (items.isEmpty) {
      return SaleResult(success: false, error: 'Panier vide');
    }

    const vatRate = AppConstants.defaultVatRate;
    double totalTtc = items.fold(0, (sum, item) => sum + item.unitPrice * item.qty);
    if (discountType == 'pct' && discountValue > 0) {
      totalTtc *= (1 - discountValue / 100);
    } else if (discountType == 'fixed' && discountValue > 0) {
      totalTtc -= discountValue;
    }
    if (loyaltyDiscountAmount > 0) {
      totalTtc = (totalTtc - loyaltyDiscountAmount).clamp(0.0, double.infinity);
    }
    final totalHt = totalTtc / (1 + vatRate);
    final tvaAmount = totalTtc - totalHt;

    final paymentLines = (payments == null || payments.isEmpty)
        ? <({String mode, double amount})>[
            paymentLine(mode: paymentMode, amount: totalTtc),
          ]
        : payments;
    final paidSum = paymentLines.fold<double>(0, (s, p) => s + p.amount);
    if ((paidSum - totalTtc).abs() > 0.01) {
      return SaleResult(
        success: false,
        error: 'Montant paiement invalide',
      );
    }

    final invoiceNumber = await _nextInvoiceNumber();
    final now = DateTime.now();
    int saleId = 0;

    try {
      await _db.transaction(() async {
        saleId = await _db.into(_db.sales).insert(
              SalesCompanion.insert(
                invoiceNumber: invoiceNumber,
                clientId: clientId != null ? Value(clientId) : const Value.absent(),
                userId: userId,
                totalTtc: totalTtc,
                totalHt: totalHt,
                tvaAmount: tvaAmount,
                discountValue: Value(discountValue),
                discountType: Value(discountType),
                paymentMode: paymentLines.length == 1 ? paymentLines.first.mode : 'split',
                status: 'completed',
                createdAt: now,
              ),
            );

        for (final p in paymentLines) {
          await _db.into(_db.salePayments).insert(
                SalePaymentsCompanion.insert(
                  saleId: saleId,
                  mode: p.mode,
                  amount: p.amount,
                  createdAt: now,
                ),
              );
        }

        final creditAmount = paymentLines
            .where((p) => p.mode == 'credit')
            .fold<double>(0, (s, p) => s + p.amount);
        if (creditAmount > 0) {
          await _db.into(_db.creditSales).insert(
                CreditSalesCompanion.insert(
                  saleId: saleId,
                  dueDate: creditDueDate ?? now.add(const Duration(days: 30)),
                  amountDue: creditAmount,
                ),
              );
        }

        for (final item in items) {
          final itemTotal = item.unitPrice * item.qty;
          await _db.into(_db.saleItems).insert(
                SaleItemsCompanion.insert(
                  saleId: saleId,
                  productId: item.productId,
                  qty: item.qty,
                  unitPrice: item.unitPrice,
                  total: itemTotal,
                  discount: const Value(0),
                ),
              );

          final product = await (_db.select(_db.products)
                ..where((p) => p.id.equals(item.productId)))
              .getSingleOrNull();
          if (product == null) continue;

          if (product.qtyStock < item.qty) {
            throw StateError('Stock insuffisant: ${product.designation}');
          }

          final newQty = product.qtyStock - item.qty;
          await (_db.update(_db.products)..where((p) => p.id.equals(item.productId)))
              .write(ProductsCompanion(qtyStock: Value(newQty)));

          await _db.into(_db.stockMovements).insert(
                StockMovementsCompanion.insert(
                  productId: item.productId,
                  type: 'sortie',
                  qty: item.qty,
                  reason: Value('Vente $invoiceNumber'),
                  refDoc: Value(invoiceNumber),
                  userId: userId,
                  createdAt: now,
                ),
              );
        }

        final session = await getOpenCashSession();
        if (session != null) {
          final cashAmount = paymentLines
              .where((p) => p.mode == 'especes')
              .fold<double>(0, (s, p) => s + p.amount);
          if (cashAmount > 0) {
            await _db.into(_db.cashMovements).insert(
                  CashMovementsCompanion.insert(
                    sessionId: session.id,
                    type: 'in',
                    amount: cashAmount,
                    reason: Value('Vente $invoiceNumber'),
                    ref: Value(invoiceNumber),
                    createdAt: now,
                  ),
                );
          }
        }
      });
    } catch (e) {
      return SaleResult(success: false, error: e.toString());
    }

    await _audit.log(
      userId: userId,
      action: 'sale_validated',
      entityType: AuditService.entityPos,
      entityId: saleId.toString(),
      details: invoiceNumber,
    );

    return SaleResult(
      success: true,
      invoiceNumber: invoiceNumber,
      saleId: saleId,
      totalTtc: totalTtc,
      totalHt: totalHt,
      tvaAmount: tvaAmount,
    );
  }
}

class SaleResult {
  SaleResult({
    required this.success,
    this.invoiceNumber,
    this.saleId,
    this.totalTtc,
    this.totalHt,
    this.tvaAmount,
    this.error,
  });
  final bool success;
  final String? invoiceNumber;
  final int? saleId;
  final double? totalTtc;
  final double? totalHt;
  final double? tvaAmount;
  final String? error;
}

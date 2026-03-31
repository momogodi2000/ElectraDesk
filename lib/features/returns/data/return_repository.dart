import 'package:drift/drift.dart';
import 'package:electradesk/core/audit/audit_service.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/network/network_data_access.dart';
import 'package:electradesk/core/security/current_user_service.dart';

class ReturnCaseRow {
  const ReturnCaseRow({
    required this.id,
    required this.status,
    required this.invoiceNumber,
    required this.refundAmount,
    required this.createdAt,
  });

  final int id;
  final String status;
  final String? invoiceNumber;
  final double refundAmount;
  final DateTime createdAt;
}

class ReturnCreateRequest {
  const ReturnCreateRequest({
    required this.invoiceNumber,
    required this.reason,
    required this.items,
  });

  final String invoiceNumber;
  final String reason;
  final List<({int productId, int qty, double unitPrice})> items;
}

class ReturnSaleItemRow {
  const ReturnSaleItemRow({
    required this.productId,
    required this.designation,
    required this.qtySold,
    required this.unitPrice,
    required this.qtyAlreadyReturned,
  });

  final int productId;
  final String designation;
  final int qtySold;
  final double unitPrice;
  final int qtyAlreadyReturned;

  int get maxReturnable => (qtySold - qtyAlreadyReturned).clamp(0, 1 << 30);
}

class SaleForReturn {
  const SaleForReturn({
    required this.saleId,
    required this.invoiceNumber,
    required this.createdAt,
    required this.items,
  });

  final int saleId;
  final String invoiceNumber;
  final DateTime createdAt;
  final List<ReturnSaleItemRow> items;
}

class ReturnRepository {
  ReturnRepository({NetworkDataAccess? net}) : _net = net ?? NetworkDataAccess();
  final NetworkDataAccess _net;
  final _audit = AuditService();

  Future<SaleForReturn?> loadSaleForReturn(String invoiceNumber) async {
    final invoice = invoiceNumber.trim();
    if (invoice.isEmpty) return null;

    final remote = await _net.client();
    if (remote != null) {
      try {
        final obj = await remote.getObject('/api/v1/sales/by-invoice/$invoice');
        if (obj == null) return null;
        final saleId = (obj['saleId'] as num?)?.toInt() ?? 0;
        final createdAt = DateTime.tryParse(obj['createdAt']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final items = (obj['items'] as List?)
                ?.whereType<Map>()
                .map((m) => m.map((k, v) => MapEntry(k.toString(), v)))
                .map(
                  (m) => ReturnSaleItemRow(
                    productId: (m['productId'] as num?)?.toInt() ?? 0,
                    designation: m['designation']?.toString() ?? '',
                    qtySold: (m['qtySold'] as num?)?.toInt() ?? 0,
                    unitPrice: (m['unitPrice'] as num?)?.toDouble() ?? 0,
                    qtyAlreadyReturned: (m['qtyAlreadyReturned'] as num?)?.toInt() ?? 0,
                  ),
                )
                .where((i) => i.productId > 0 && i.qtySold > 0)
                .toList() ??
            const <ReturnSaleItemRow>[];

        if (saleId <= 0) return null;
        return SaleForReturn(
          saleId: saleId,
          invoiceNumber: invoice,
          createdAt: createdAt,
          items: items,
        );
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final sale = await (db.select(db.sales)..where((s) => s.invoiceNumber.equals(invoice)))
        .getSingleOrNull();
    if (sale == null) return null;

    final saleItems = await (db.select(db.saleItems)..where((i) => i.saleId.equals(sale.id)))
        .get();
    if (saleItems.isEmpty) {
      return SaleForReturn(
        saleId: sale.id,
        invoiceNumber: sale.invoiceNumber,
        createdAt: sale.createdAt,
        items: const [],
      );
    }

    final products = await (db.select(db.products)
          ..where((p) => p.id.isIn(saleItems.map((e) => e.productId))))
        .get();
    final productName = {for (final p in products) p.id: p.designation};

    final returnCases = await (db.select(db.returnCases)
          ..where((r) => r.saleId.equals(sale.id) & r.status.isNotIn(['rejected'])))
        .get();
    final returnCaseIds = returnCases.map((r) => r.id).toList();
    final returnedItems = returnCaseIds.isEmpty
        ? const <ReturnItem>[]
        : await (db.select(db.returnItems)
              ..where((i) => i.returnCaseId.isIn(returnCaseIds)))
            .get();
    final returnedQtyByProduct = <int, int>{};
    for (final ri in returnedItems) {
      returnedQtyByProduct.update(ri.productId, (v) => v + ri.qty, ifAbsent: () => ri.qty);
    }

    final items = saleItems
        .map(
          (si) => ReturnSaleItemRow(
            productId: si.productId,
            designation: productName[si.productId] ?? 'Produit #${si.productId}',
            qtySold: si.qty,
            unitPrice: si.unitPrice,
            qtyAlreadyReturned: returnedQtyByProduct[si.productId] ?? 0,
          ),
        )
        .toList();

    return SaleForReturn(
      saleId: sale.id,
      invoiceNumber: sale.invoiceNumber,
      createdAt: sale.createdAt,
      items: items,
    );
  }

  Future<List<ReturnCaseRow>> listReturns() async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        final items = await remote.getItems('/api/v1/returns');
        return items.map((m) {
          return ReturnCaseRow(
            id: (m['id'] as num?)?.toInt() ?? 0,
            status: m['status']?.toString() ?? '',
            invoiceNumber: m['invoiceNumber']?.toString(),
            refundAmount: (m['refundAmount'] as num?)?.toDouble() ?? 0,
            createdAt: DateTime.tryParse(m['createdAt']?.toString() ?? '') ??
                DateTime.fromMillisecondsSinceEpoch(0),
          );
        }).toList();
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final rows = await (db.select(db.returnCases)
          ..orderBy([(r) => OrderingTerm.desc(r.createdAt)]))
        .get();
    return rows
        .map(
          (r) => ReturnCaseRow(
            id: r.id,
            status: r.status,
            invoiceNumber: r.invoiceNumber,
            refundAmount: r.refundAmount,
            createdAt: r.createdAt,
          ),
        )
        .toList();
  }

  Future<int?> createReturn(ReturnCreateRequest req) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        final userId = await CurrentUserService.userId();
        return await remote.postObject('/api/v1/returns', {
          'invoiceNumber': req.invoiceNumber,
          'reason': req.reason,
          ...?(userId == null ? null : <String, Object?>{'userId': userId}),
          'items': req.items
              .map(
                (i) => {
                  'productId': i.productId,
                  'qty': i.qty,
                  'unitPrice': i.unitPrice,
                },
              )
              .toList(),
        });
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final now = DateTime.now();

    // Resolve sale (optional).
    final sale = await (db.select(db.sales)
          ..where((s) => s.invoiceNumber.equals(req.invoiceNumber.trim())))
        .getSingleOrNull();

    // Build refund total.
    final refundAmount = req.items.fold<double>(
      0,
      (s, i) => s + i.unitPrice * i.qty,
    );

    return db.transaction(() async {
      final userId = await CurrentUserService.userId();
      if (userId == null) {
        throw StateError('Utilisateur non connecté');
      }
      final returnId = await db.into(db.returnCases).insert(
            ReturnCasesCompanion.insert(
              saleId: sale == null ? const Value.absent() : Value(sale.id),
              invoiceNumber: Value(req.invoiceNumber.trim()),
              status: 'requested',
              reason: req.reason.trim().isEmpty
                  ? const Value.absent()
                  : Value(req.reason.trim()),
              refundAmount: Value(refundAmount),
              userId: userId,
              createdAt: now,
              updatedAt: now,
            ),
          );

      for (final i in req.items) {
        await db.into(db.returnItems).insert(
              ReturnItemsCompanion.insert(
                returnCaseId: returnId,
                productId: i.productId,
                qty: i.qty,
                unitPrice: i.unitPrice,
                total: i.unitPrice * i.qty,
              ),
            );
      }

      await _audit.log(
        userId: userId,
        action: 'return_created',
        entityType: AuditService.entityReturns,
        entityId: returnId.toString(),
        details: req.invoiceNumber,
      );

      return returnId;
    });
  }

  Future<bool> approveReturn(int returnId) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        return await remote.putObject('/api/v1/returns/$returnId', {'status': 'approved'});
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final now = DateTime.now();
    final rc = await (db.select(db.returnCases)..where((r) => r.id.equals(returnId)))
        .getSingleOrNull();
    if (rc == null) return false;

    final items = await (db.select(db.returnItems)
          ..where((i) => i.returnCaseId.equals(returnId)))
        .get();

    return db.transaction(() async {
      await (db.update(db.returnCases)..where((r) => r.id.equals(returnId))).write(
        ReturnCasesCompanion(
          status: const Value('approved'),
          updatedAt: Value(now),
        ),
      );

      for (final it in items) {
        final product = await (db.select(db.products)
              ..where((p) => p.id.equals(it.productId)))
            .getSingleOrNull();
        if (product == null) continue;

        final newQty = product.qtyStock + it.qty;
        await (db.update(db.products)..where((p) => p.id.equals(it.productId))).write(
          ProductsCompanion(qtyStock: Value(newQty)),
        );

        await db.into(db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: it.productId,
                type: 'entree',
                qty: it.qty,
                reason: Value('Retour ${rc.invoiceNumber ?? ''}'.trim()),
                refDoc: Value(rc.invoiceNumber),
                userId: rc.userId,
                createdAt: now,
              ),
            );
      }
      await _audit.log(
        userId: rc.userId,
        action: 'return_approved',
        entityType: AuditService.entityReturns,
        entityId: returnId.toString(),
        details: rc.invoiceNumber,
      );
      return true;
    });
  }

  Future<bool> rejectReturn(int returnId, {String? reason}) async {
    final remote = await _net.client();
    if (remote != null) {
      try {
        return await remote.putObject(
          '/api/v1/returns/$returnId',
          {
            'status': 'rejected',
            ...?(reason == null ? null : <String, Object?>{'reason': reason}),
          },
        );
      } finally {
        remote.dispose();
      }
    }

    final db = getIt<AppDatabase>();
    final rc = await (db.select(db.returnCases)..where((r) => r.id.equals(returnId)))
        .getSingleOrNull();
    if (rc == null) return false;
    final now = DateTime.now();
    await (db.update(db.returnCases)..where((r) => r.id.equals(returnId))).write(
      ReturnCasesCompanion(
        status: const Value('rejected'),
        reason: reason == null || reason.trim().isEmpty
            ? const Value.absent()
            : Value(reason.trim()),
        updatedAt: Value(now),
      ),
    );
    await _audit.log(
      userId: rc.userId,
      action: 'return_rejected',
      entityType: AuditService.entityReturns,
      entityId: returnId.toString(),
      details: rc.invoiceNumber,
    );
    return true;
  }
}


import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/purchase_orders/data/purchase_order_repository.dart';
import 'package:electradesk/features/purchase_orders/presentation/widgets/purchase_order_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class PurchaseOrdersPage extends ConsumerStatefulWidget {
  const PurchaseOrdersPage({super.key});

  @override
  ConsumerState<PurchaseOrdersPage> createState() =>
      _PurchaseOrdersPageState();
}

class _PurchaseOrdersPageState extends ConsumerState<PurchaseOrdersPage> {
  final _repo = PurchaseOrderRepository();
  List<PurchaseOrder> _orders = [];
  final Map<int, List<PurchaseOrderItem>> _itemsByOrder = {};
  final Map<int, Supplier> _supplierByOrder = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final db = getIt<AppDatabase>();
    _orders = await _repo.getAllOrders();
    for (final o in _orders) {
      _itemsByOrder[o.id] = await _repo.getOrderItems(o.id);
      final sup = await (db.select(db.suppliers)..where((s) => s.id.equals(o.supplierId))).getSingleOrNull();
      if (sup != null) _supplierByOrder[o.id] = sup;
    }
    setState(() => _loading = false);
  }

  Future<void> _showForm() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const PurchaseOrderFormDialog(),
    );
    if (result == true && mounted) _load();
  }

  Future<void> _markAsSent(PurchaseOrder order) async {
    if (order.status != 'draft') return;
    await _repo.updateOrder(order.copyWith(status: 'sent'));
    if (mounted) _load();
  }

  Future<void> _receiveOrder(PurchaseOrder order) async {
    final items = _itemsByOrder[order.id] ?? [];
    if (items.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Réceptionner la commande'),
        content: Text(
          'Réceptionner ${items.length} ligne(s) et mettre à jour le stock ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Réceptionner'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final userId = ref.read(authNotifierProvider).valueOrNull?.id;
    if (userId == null) return;
    final db = getIt<AppDatabase>();
    final now = DateTime.now();
    await db.transaction(() async {
      for (final item in items) {
        final qty = item.qtyOrdered - item.qtyReceived;
        if (qty <= 0) continue;
        await (db.update(db.products)
              ..where((p) => p.id.equals(item.productId)))
            .write(ProductsCompanion(
              qtyStock: Value(
                (await (db.select(db.products)
                          ..where((p) => p.id.equals(item.productId)))
                    .getSingle())
                    .qtyStock +
                    qty,
              ),
            ));
        await db.into(db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: item.productId,
                type: 'entree',
                qty: qty,
                reason: Value('Réception BC-${order.id}'),
                refDoc: Value('BC-${order.id}'),
                userId: userId,
                createdAt: now,
              ),
            );
        await _repo.updateOrderItem(item.copyWith(qtyReceived: item.qtyOrdered));
      }
      final allItems = await _repo.getOrderItems(order.id);
      final allReceived =
          allItems.every((i) => i.qtyReceived >= i.qtyOrdered);
      await _repo.updateOrder(
        order.copyWith(
          status: allReceived ? 'received' : 'partial',
          receivedAt: Value(allReceived ? now : null),
        ),
      );
    });
    if (mounted) _load();
  }

  String _statusLabel(String s) {
    switch (s) {
      case 'draft':
        return 'Brouillon';
      case 'sent':
        return 'Envoyé';
      case 'partial':
        return 'Partiel';
      case 'received':
        return 'Reçu';
      default:
        return s;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Commandes fournisseurs',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? const Center(child: Text('Aucune commande'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _orders.length,
                  itemBuilder: (_, i) {
                    final o = _orders[i];
                    final items = _itemsByOrder[o.id] ?? [];
                    final supplier = _supplierByOrder[o.id];
                    final total = items.fold<double>(
                      0,
                      (s, it) => s + it.unitPriceHt * it.qtyOrdered,
                    );
                    final canReceive = o.status != 'received' &&
                        items.any((it) => it.qtyReceived < it.qtyOrdered);
                    final canSend = o.status == 'draft';
                    return Card(
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          child: Text('${o.id}'),
                        ),
                        title: Text(
                          supplier?.name ?? 'Fournisseur #${o.supplierId}',
                        ),
                        subtitle: Text(
                          '${_statusLabel(o.status)} • ${CurrencyFormatter.formatXaf(total)}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (canSend)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: OutlinedButton(
                                  onPressed: () => _markAsSent(o),
                                  child: const Text('Envoyer'),
                                ),
                              ),
                            if (canReceive)
                              FilledButton(
                                onPressed: () => _receiveOrder(o),
                                child: const Text('Réceptionner'),
                              ),
                          ],
                        ),
                        children: [
                          ...items.map(
                            (it) => FutureBuilder<Product?>(
                              future: (getIt<AppDatabase>()
                                      .select(getIt<AppDatabase>().products)
                                    ..where((p) => p.id.equals(it.productId)))
                                  .getSingleOrNull(),
                              builder: (ctx, snap) {
                                final p = snap.data;
                                return ListTile(
                                  title: Text(p?.designation ?? 'Produit #${it.productId}'),
                                  subtitle: Text(
                                    '${it.qtyOrdered} x ${CurrencyFormatter.formatXaf(it.unitPriceHt)}',
                                  ),
                                  trailing: Text(
                                    'Reçu: ${it.qtyReceived}/${it.qtyOrdered}',
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

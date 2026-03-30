import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/purchase_orders/data/purchase_order_repository.dart';
import 'package:electradesk/features/purchase_orders/presentation/widgets/purchase_order_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

class PurchaseOrdersPage extends ConsumerStatefulWidget {
  const PurchaseOrdersPage({super.key});

  @override
  ConsumerState<PurchaseOrdersPage> createState() => _PurchaseOrdersPageState();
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
    _itemsByOrder.clear();
    _supplierByOrder.clear();
    for (final order in _orders) {
      _itemsByOrder[order.id] = await _repo.getOrderItems(order.id);
      final supplier = await (db.select(db.suppliers)..where((s) => s.id.equals(order.supplierId)))
          .getSingleOrNull();
      if (supplier != null) _supplierByOrder[order.id] = supplier;
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showForm() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => const PurchaseOrderFormDialog(),
    );
    if (result == true && mounted) {
      await _load();
    }
  }

  Future<void> _markAsSent(PurchaseOrder order) async {
    if (order.status != 'draft') return;
    await _repo.updateOrder(order.copyWith(status: 'sent'));
    if (mounted) {
      await _load();
    }
  }

  Future<void> _receiveOrder(PurchaseOrder order) async {
    final items = _itemsByOrder[order.id] ?? [];
    if (items.isEmpty) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Receive order'),
        content: Text('Receive ${items.length} line(s) and update stock?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Receive'),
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

        await (db.update(db.products)..where((p) => p.id.equals(item.productId))).write(
          ProductsCompanion(
            qtyStock: Value(
              (await (db.select(db.products)..where((p) => p.id.equals(item.productId))).getSingle())
                      .qtyStock +
                  qty,
            ),
          ),
        );

        await db.into(db.stockMovements).insert(
              StockMovementsCompanion.insert(
                productId: item.productId,
                type: 'entree',
                qty: qty,
                reason: Value('PO receipt #${order.id}'),
                refDoc: Value('PO-${order.id}'),
                userId: userId,
                createdAt: now,
              ),
            );

        await _repo.updateOrderItem(item.copyWith(qtyReceived: item.qtyOrdered));
      }

      final allItems = await _repo.getOrderItems(order.id);
      final allReceived = allItems.every((i) => i.qtyReceived >= i.qtyOrdered);

      await _repo.updateOrder(
        order.copyWith(
          status: allReceived ? 'received' : 'partial',
          receivedAt: Value(allReceived ? now : null),
        ),
      );
    });

    if (mounted) {
      await _load();
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'draft':
        return 'Draft';
      case 'sent':
        return 'Sent';
      case 'partial':
        return 'Partial';
      case 'received':
        return 'Received';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Purchase orders',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _orders.isEmpty
              ? EmptyStatePanel(
                  icon: Icons.receipt_long_outlined,
                  title: 'No purchase orders yet',
                  action: FilledButton.icon(
                    onPressed: _showForm,
                    icon: const Icon(Icons.add),
                    label: const Text('Create order'),
                  ),
                )
              : Column(
                  children: [
                    PageSectionCard(
                      child: PageHeader(
                        title: 'Purchase orders',
                        subtitle: '${_orders.length} order(s) tracked',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _orders.length,
                        itemBuilder: (_, i) {
                          final order = _orders[i];
                          final items = _itemsByOrder[order.id] ?? [];
                          final supplier = _supplierByOrder[order.id];
                          final total = items.fold<double>(
                            0,
                            (sum, it) => sum + it.unitPriceHt * it.qtyOrdered,
                          );
                          final canReceive = order.status != 'received' &&
                              items.any((it) => it.qtyReceived < it.qtyOrdered);
                          final canSend = order.status == 'draft';

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: PageSectionCard(
                              padding: EdgeInsets.zero,
                              child: ExpansionTile(
                                leading: CircleAvatar(child: Text('${order.id}')),
                                title: Text(
                                  supplier?.name ?? 'Supplier #${order.supplierId}',
                                ),
                                subtitle: Text(
                                  '${_statusLabel(order.status)} | ${CurrencyFormatter.formatXaf(total)}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (canSend)
                                      Padding(
                                        padding: const EdgeInsets.only(right: 8),
                                        child: OutlinedButton(
                                          onPressed: () => _markAsSent(order),
                                          child: const Text('Send'),
                                        ),
                                      ),
                                    if (canReceive)
                                      FilledButton(
                                        onPressed: () => _receiveOrder(order),
                                        child: const Text('Receive'),
                                      ),
                                  ],
                                ),
                                children: [
                                  ...items.map(
                                    (item) => FutureBuilder<Product?>(
                                      future: (getIt<AppDatabase>()
                                            .select(getIt<AppDatabase>().products)
                                          ..where((p) => p.id.equals(item.productId)))
                                          .getSingleOrNull(),
                                      builder: (ctx, snap) {
                                        final product = snap.data;
                                        return ListTile(
                                          title: Text(
                                            product?.designation ?? 'Product #${item.productId}',
                                          ),
                                          subtitle: Text(
                                            '${item.qtyOrdered} x ${CurrencyFormatter.formatXaf(item.unitPriceHt)}',
                                          ),
                                          trailing: Text(
                                            'Received: ${item.qtyReceived}/${item.qtyOrdered}',
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

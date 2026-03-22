import 'package:flutter/material.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/purchase_orders/data/purchase_order_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PurchaseOrderFormDialog extends ConsumerStatefulWidget {
  const PurchaseOrderFormDialog({super.key});

  @override
  ConsumerState<PurchaseOrderFormDialog> createState() =>
      _PurchaseOrderFormDialogState();
}

class _PurchaseOrderFormDialogState
    extends ConsumerState<PurchaseOrderFormDialog> {
  final _repo = PurchaseOrderRepository();
  final _db = getIt<AppDatabase>();
  Supplier? _selectedSupplier;
  List<Supplier> _suppliers = [];
  final List<_LineItem> _lines = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSuppliers();
  }

  Future<void> _loadSuppliers() async {
    _suppliers = await _db.select(_db.suppliers).get();
    setState(() => _loading = false);
  }

  void _addLine() {
    setState(() => _lines.add(_LineItem(productId: 0, qty: 1, unitPrice: 0)));
  }

  void _removeLine(int i) {
    setState(() => _lines.removeAt(i));
  }

  Future<void> _save() async {
    if (_selectedSupplier == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélectionnez un fournisseur')),
      );
      return;
    }
    if (_lines.isEmpty || _lines.any((l) => l.productId == 0 || l.qty < 1)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ajoutez au moins une ligne valide')),
      );
      return;
    }
    final userId = ref.read(authNotifierProvider).valueOrNull?.id;
    if (userId == null) return;
    final orderId = await _repo.insertOrder(
      PurchaseOrdersCompanion.insert(
        supplierId: _selectedSupplier!.id,
        status: 'draft',
        createdAt: DateTime.now(),
        userId: userId,
      ),
    );
    for (final line in _lines) {
      await _repo.insertOrderItem(
        PurchaseOrderItemsCompanion.insert(
          orderId: orderId,
          productId: line.productId,
          qtyOrdered: line.qty,
          unitPriceHt: line.unitPrice,
        ),
      );
    }
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AlertDialog(
        content: SizedBox(
          width: 200,
          height: 100,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    return AlertDialog(
      title: const Text('Nouvelle commande fournisseur'),
      content: StatefulBuilder(
        builder: (ctx, setState) {
          return SingleChildScrollView(
            child: SizedBox(
              width: 500,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<Supplier>(
                    // ignore: deprecated_member_use
                    value: _selectedSupplier,
                    decoration: const InputDecoration(labelText: 'Fournisseur *'),
                    items: _suppliers
                        .map((s) => DropdownMenuItem(
                              value: s,
                              child: Text(s.name),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedSupplier = v),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Lignes'),
                      TextButton.icon(
                        onPressed: _addLine,
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter'),
                      ),
                    ],
                  ),
                  ...List.generate(_lines.length, (i) {
                    final line = _lines[i];
                    return KeyedSubtree(
                      key: ValueKey('$i-${line.productId}-${line.qty}'),
                      child: _LineEditor(
                        line: line,
                        onChanged: (l) => setState(() => _lines[i] = l),
                        onRemove: () => _removeLine(i),
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _save,
          child: const Text('Créer'),
        ),
      ],
    );
  }
}

class _LineItem {
  _LineItem({required this.productId, required this.qty, required this.unitPrice});
  int productId;
  int qty;
  double unitPrice;
}

class _LineEditor extends StatelessWidget {
  const _LineEditor({
    required this.line,
    required this.onChanged,
    required this.onRemove,
  });

  final _LineItem line;
  final void Function(_LineItem) onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Product>>(
      future: getIt<AppDatabase>().select(getIt<AppDatabase>().products).get(),
      builder: (ctx, snap) {
        final products = snap.data ?? [];
        Product? selected;
        for (final p in products) {
          if (p.id == line.productId) {
            selected = p;
            break;
          }
        }
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<Product>(
                    // ignore: deprecated_member_use
                    value: selected,
                    decoration: const InputDecoration(
                      labelText: 'Produit',
                      isDense: true,
                    ),
                    items: products
                        .map((p) => DropdownMenuItem(
                              value: p,
                              child: Text('${p.ref} - ${p.designation}'),
                            ))
                        .toList(),
                    onChanged: (p) {
                      if (p != null) {
                        onChanged(_LineItem(
                          productId: p.id,
                          qty: line.qty,
                          unitPrice: p.purchasePriceHt,
                        ));
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 80,
                  child: TextFormField(
                    initialValue: line.qty.toString(),
                    decoration: const InputDecoration(labelText: 'Qté'),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final q = int.tryParse(v) ?? 0;
                      onChanged(_LineItem(
                        productId: line.productId,
                        qty: q,
                        unitPrice: line.unitPrice,
                      ));
                    },
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 100,
                  child: TextFormField(
                    initialValue: line.unitPrice.toString(),
                    decoration: const InputDecoration(labelText: 'Prix HT'),
                    keyboardType: TextInputType.number,
                    onChanged: (v) {
                      final p = double.tryParse(v) ?? 0;
                      onChanged(_LineItem(
                        productId: line.productId,
                        qty: line.qty,
                        unitPrice: p,
                      ));
                    },
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  onPressed: onRemove,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

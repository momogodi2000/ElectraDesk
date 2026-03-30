import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/stock/data/stock_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

class StockPage extends ConsumerStatefulWidget {
  const StockPage({super.key});

  @override
  ConsumerState<StockPage> createState() => _StockPageState();
}

class _StockPageState extends ConsumerState<StockPage> {
  final _stockRepo = StockRepository();
  final _productRepo = ProductRepository();
  List<Product> _products = [];
  List<StockMovement> _movements = [];
  bool _loading = true;
  bool _showMovements = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _products = await _productRepo.getAllProducts();
    _movements = await _stockRepo.getMovements();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showEntryDialog() async {
    final products = await _productRepo.getAllProducts();
    if (products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No product found. Create one first.')),
        );
      }
      return;
    }
    if (!mounted) return;
    Product? selected = products.first;
    final qtyController = TextEditingController(text: '1');
    final reasonController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Stock entry'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Product>(
                  initialValue: selected,
                  items: products
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text('${p.ref} - ${p.designation}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialogState(() => selected = v),
                  decoration: const InputDecoration(labelText: 'Product'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyController,
                  decoration: const InputDecoration(labelText: 'Quantity *'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                    labelText: 'Reason (ex: Supplier reception)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final selectedProduct = selected;
    if (ok == true &&
        selectedProduct != null &&
        mounted &&
        ref.read(authNotifierProvider).valueOrNull != null) {
      final qty = int.tryParse(qtyController.text) ?? 0;
      if (qty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid quantity')),
        );
        return;
      }
      await _stockRepo.addStockEntry(
        productId: selectedProduct.id,
        qty: qty,
        reason: reasonController.text.trim().isEmpty
            ? 'Manual stock entry'
            : reasonController.text.trim(),
        userId: ref.read(authNotifierProvider).valueOrNull!.id,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Stock entry saved')),
        );
      }
    }
  }

  Future<void> _showInventoryDialog() async {
    final products = await _productRepo.getAllProducts();
    if (products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No product found')),
        );
      }
      return;
    }
    if (!mounted) return;
    Product? selected = products.first;
    final countController = TextEditingController(
      text: selected.qtyStock.toString(),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Inventory count'),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Product>(
                  initialValue: selected,
                  items: products
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(
                            '${p.ref} - ${p.designation} (system: ${p.qtyStock})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setDialogState(() {
                      selected = v;
                      countController.text = v?.qtyStock.toString() ?? '0';
                    });
                  },
                  decoration: const InputDecoration(labelText: 'Product'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: countController,
                  decoration: const InputDecoration(labelText: 'Counted quantity *'),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setDialogState(() {}),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Difference: ${(int.tryParse(countController.text) ?? 0) - selected!.qtyStock}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    final selectedProduct = selected;
    if (ok == true &&
        selectedProduct != null &&
        mounted &&
        ref.read(authNotifierProvider).valueOrNull != null) {
      final count = int.tryParse(countController.text) ?? 0;
      if (count < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid quantity')),
        );
        return;
      }
      await _stockRepo.recordInventory(
        productId: selectedProduct.id,
        countedQty: count,
        userId: ref.read(authNotifierProvider).valueOrNull!.id,
      );
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Inventory saved')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Stock',
      actions: [
        TextButton.icon(
          onPressed: _showEntryDialog,
          icon: const Icon(Icons.add_box),
          label: const Text('Stock entry'),
        ),
        TextButton.icon(
          onPressed: _showInventoryDialog,
          icon: const Icon(Icons.inventory),
          label: const Text('Inventory'),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _showMovements = !_showMovements),
          icon: const Icon(Icons.history),
          label: Text(_showMovements ? 'Products' : 'Movements'),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                PageSectionCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: PageHeader(
                          title: _showMovements ? 'Stock movements' : 'Stock overview',
                          subtitle: _showMovements
                              ? '${_movements.length} movement(s)'
                              : '${_products.length} product(s)',
                        ),
                      ),
                      const SizedBox(width: 12),
                      MetricTile(
                        title: 'Low stock',
                        value:
                            '${_products.where((p) => p.qtyStock <= p.thresholdAlert).length}',
                        icon: Icons.warning_amber_rounded,
                        highlight:
                            _products.any((p) => p.qtyStock <= p.thresholdAlert),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _showMovements ? _buildMovementsList() : _buildProductsList(),
                ),
              ],
            ),
    );
  }

  Widget _buildProductsList() {
    final l10n = AppLocalizations.of(context)!;
    if (_products.isEmpty) {
      return EmptyStatePanel(
        icon: Icons.inventory_2_rounded,
        title: l10n.noProductStock,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _products.length,
      itemBuilder: (_, i) {
        final product = _products[i];
        final isLow = product.qtyStock <= product.thresholdAlert;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PageSectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: ListTile(
              title: Text('${product.ref} - ${product.designation}'),
              subtitle:
                  Text('Stock: ${product.qtyStock} | Threshold: ${product.thresholdAlert}'),
              trailing: Text(
                CurrencyFormatter.formatXaf(product.salePriceTtc),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isLow ? Theme.of(context).colorScheme.error : null,
                    ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMovementsList() {
    final l10n = AppLocalizations.of(context)!;
    if (_movements.isEmpty) {
      return EmptyStatePanel(
        icon: Icons.timeline_rounded,
        title: l10n.noMovement,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: _movements.length,
      itemBuilder: (_, i) {
        final movement = _movements[i];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: PageSectionCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: ListTile(
              title: Text('${movement.type} - Qty: ${movement.qty}'),
              subtitle: Text(movement.reason ?? ''),
              trailing: Text(
                _formatDate(movement.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

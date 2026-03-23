import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/stock/data/stock_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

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
    setState(() => _loading = false);
  }

  Future<void> _showEntryDialog() async {
    final products = await _productRepo.getAllProducts();
    if (products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun produit. Créez-en d\'abord.')),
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
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Entrée de stock'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Product>(
                  // ignore: deprecated_member_use
                  value: selected,
                  items: products
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text('${p.ref} - ${p.designation}'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => selected = v),
                  decoration: const InputDecoration(labelText: 'Produit'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: qtyController,
                  decoration: const InputDecoration(labelText: 'Quantité *'),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: reasonController,
                  decoration: const InputDecoration(
                      labelText: 'Raison (ex: Réception fournisseur)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Valider'),
            ),
          ],
        ),
      ),
    );
    final sel = selected;
    if (ok == true &&
        sel != null &&
        mounted &&
        ref.read(authNotifierProvider).valueOrNull != null) {
      final qty = int.tryParse(qtyController.text) ?? 0;
      if (qty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quantité invalide')),
        );
        return;
      }
      await _stockRepo.addStockEntry(
        productId: sel.id,
        qty: qty,
        reason: reasonController.text.trim().isEmpty
            ? 'Entrée manuelle'
            : reasonController.text.trim(),
        userId: ref.read(authNotifierProvider).valueOrNull!.id,
      );
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Entrée enregistrée')),
        );
      }
    }
  }

  Future<void> _showInventoryDialog() async {
    final products = await _productRepo.getAllProducts();
    if (products.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Aucun produit')),
        );
      }
      return;
    }
    if (!mounted) return;
    Product? selected = products.first;
    final countController = TextEditingController(
        text: selected.qtyStock.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Inventaire'),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<Product>(
                  // ignore: deprecated_member_use
                  value: selected,
                  items: products
                      .map((p) => DropdownMenuItem(
                            value: p,
                            child: Text(
                                '${p.ref} - ${p.designation} (système: ${p.qtyStock})'),
                          ))
                      .toList(),
                  onChanged: (v) {
                    setState(() {
                      selected = v;
                      countController.text = v?.qtyStock.toString() ?? '0';
                    });
                  },
                  decoration: const InputDecoration(labelText: 'Produit'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: countController,
                  decoration: const InputDecoration(
                      labelText: 'Quantité comptée *'),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Écart: ${(int.tryParse(countController.text) ?? 0) - selected!.qtyStock}',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Valider'),
            ),
          ],
        ),
      ),
    );
    final selInv = selected;
    if (ok == true &&
        selInv != null &&
        mounted &&
        ref.read(authNotifierProvider).valueOrNull != null) {
      final count = int.tryParse(countController.text) ?? 0;
      if (count < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Quantité invalide')),
        );
        return;
      }
      await _stockRepo.recordInventory(
        productId: selInv.id,
        countedQty: count,
        userId: ref.read(authNotifierProvider).valueOrNull!.id,
      );
      _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Inventaire enregistré')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Gestion du Stock',
      actions: [
        TextButton.icon(
          onPressed: _showEntryDialog,
          icon: const Icon(Icons.add_box),
          label: const Text('Entrée stock'),
        ),
        TextButton.icon(
          onPressed: _showInventoryDialog,
          icon: const Icon(Icons.inventory),
          label: const Text('Inventaire'),
        ),
        TextButton.icon(
          onPressed: () => setState(() => _showMovements = !_showMovements),
          icon: const Icon(Icons.history),
          label: Text(_showMovements ? 'Produits' : 'Mouvements'),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _showMovements
              ? _buildMovementsList()
              : _buildProductsList(),
    );
  }

  Widget _buildProductsList() {
    final l10n = AppLocalizations.of(context)!;
    if (_products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              l10n.noProductStock,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _products.length,
      itemBuilder: (_, i) {
        final p = _products[i];
        final isLow = p.qtyStock <= p.thresholdAlert;
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          color: isLow ? Colors.orange.shade50 : null,
          child: ListTile(
            title: Text('${p.ref} - ${p.designation}'),
            subtitle: Text('Stock: ${p.qtyStock} | Seuil: ${p.thresholdAlert}'),
            trailing: Text(
              CurrencyFormatter.formatXaf(p.salePriceTtc),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        );
      },
    );
  }

  Widget _buildMovementsList() {
    final l10n = AppLocalizations.of(context)!;
    if (_movements.isEmpty) {
      return Center(child: Text(l10n.noMovement));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _movements.length,
      itemBuilder: (_, i) {
        final m = _movements[i];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('${m.type} - Qty: ${m.qty}'),
            subtitle: Text(m.reason ?? ''),
            trailing: Text(
              _formatDate(m.createdAt),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  List<Product> _products = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    final db = getIt<AppDatabase>();
    final list = await db.select(db.products).get();
    setState(() {
      _products = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Catalogue Produits',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () async {
            final added = await showDialog<bool>(
              context: context,
              builder: (_) => const ProductFormDialog(),
            );
            if (added == true) _loadProducts();
          },
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inventory_2, size: 64, color: Colors.grey[400]),
                      const SizedBox(height: 16),
                      Text(
                        'Aucun produit',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () async {
                          final added = await showDialog<bool>(
                            context: context,
                            builder: (_) => const ProductFormDialog(),
                          );
                          if (added == true) _loadProducts();
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Ajouter un produit'),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        title: Text(p.designation),
                        subtitle: Text('Réf: ${p.ref} | Stock: ${p.qtyStock}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              CurrencyFormatter.formatXaf(p.salePriceTtc),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () async {
                                final updated = await showDialog<bool>(
                                  context: context,
                                  builder: (_) => ProductFormDialog(product: p),
                                );
                                if (updated == true) _loadProducts();
                              },
                            ),
                          ],
                        ),
                        onTap: () async {
                          final updated = await showDialog<bool>(
                            context: context,
                            builder: (_) => ProductFormDialog(product: p),
                          );
                          if (updated == true) _loadProducts();
                        },
                      ),
                    );
                  },
                ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:electradesk/features/products/services/product_label_service.dart';
import 'package:printing/printing.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key});

  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  final _productRepo = ProductRepository();
  final _labelService = ProductLabelService();
  List<Product> _products = [];
  bool _loading = true;
  static const int _pageSize = 50;
  int _offset = 0;
  bool _hasMore = true;
  bool _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts({bool reset = true}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _offset = 0;
        _hasMore = true;
      });
    }
    final list = await _productRepo.getProductsPage(
      reset ? 0 : _offset,
      _pageSize,
    );
    if (mounted) {
      setState(() {
        if (reset) {
          _products = list;
        } else {
          _products.addAll(list);
        }
        _offset += list.length;
        _hasMore = list.length >= _pageSize;
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    await _loadProducts(reset: false);
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Catalogue Produits',
      actions: [
        IconButton(
          icon: const Icon(Icons.print_outlined),
          tooltip: 'Imprimer étiquettes (page)',
          onPressed: _products.isEmpty
              ? null
              : () async {
                  final pdf = await _labelService.buildLabelsPdf(_products);
                  if (!context.mounted) return;
                  await showDialog<void>(
                    context: context,
                    builder: (_) => Dialog(
                      child: SizedBox(
                        width: 900,
                        height: 700,
                        child: PdfPreview(
                          build: (_) async => pdf.save(),
                        ),
                      ),
                    ),
                  );
                },
        ),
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
                  itemCount: _products.length + (_hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index >= _products.length) {
                      if (_loadingMore) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }
                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Center(
                          child: OutlinedButton(
                            onPressed: _loadMore,
                            child: const Text('Charger plus'),
                          ),
                        ),
                      );
                    }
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
                              icon: const Icon(Icons.qr_code_2),
                              tooltip: 'Imprimer étiquette',
                              onPressed: () async {
                                final pdf = await _labelService.buildLabelsPdf([p]);
                                if (!context.mounted) return;
                                await showDialog<void>(
                                  context: context,
                                  builder: (_) => Dialog(
                                    child: SizedBox(
                                      width: 800,
                                      height: 600,
                                      child: PdfPreview(
                                        build: (_) async => pdf.save(),
                                      ),
                                    ),
                                  ),
                                );
                              },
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

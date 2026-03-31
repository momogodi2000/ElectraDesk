import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/products/presentation/widgets/product_form_dialog.dart';
import 'package:electradesk/features/products/services/product_label_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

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
    final list = await _productRepo.getProductsPage(reset ? 0 : _offset, _pageSize);
    if (!mounted) return;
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

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    await _loadProducts(reset: false);
  }

  Future<void> _openForm([Product? product]) async {
    final updated = await showDialog<bool>(
      context: context,
      builder: (_) => ProductFormDialog(product: product),
    );
    if (updated == true) {
      await _loadProducts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.products,
      actions: [
        IconButton(
          icon: const Icon(Icons.print_outlined),
          tooltip: l10n.printReport,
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
                        child: PdfPreview(build: (_) async => pdf.save()),
                      ),
                    ),
                  );
                },
        ),
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: l10n.addProduct,
          onPressed: () => _openForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _products.isEmpty
              ? EmptyStatePanel(
                  icon: Icons.inventory_2_rounded,
                  title: l10n.noProduct,
                  action: FilledButton.icon(
                    onPressed: () => _openForm(),
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addProduct),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: _products.length + (_hasMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    if (index >= _products.length) {
                      if (_loadingMore) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      return Center(
                        child: OutlinedButton(
                          onPressed: _loadMore,
                          child: Text(l10n.loadMore),
                        ),
                      );
                    }

                    final p = _products[index];
                    return PageSectionCard(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: ListTile(
                        title: Text(p.designation),
                        subtitle: Text('Ref: ${p.ref} | Stock: ${p.qtyStock}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              p.isPublic == 1 ? Icons.public_rounded : Icons.public_off_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              CurrencyFormatter.formatXaf(p.salePriceTtc),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.qr_code_2),
                              tooltip: l10n.printReport,
                              onPressed: () async {
                                final pdf = await _labelService.buildLabelsPdf([p]);
                                if (!context.mounted) return;
                                await showDialog<void>(
                                  context: context,
                                  builder: (_) => Dialog(
                                    child: SizedBox(
                                      width: 800,
                                      height: 600,
                                      child: PdfPreview(build: (_) async => pdf.save()),
                                    ),
                                  ),
                                );
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _openForm(p),
                            ),
                          ],
                        ),
                        onTap: () => _openForm(p),
                      ),
                    );
                  },
                ),
    );
  }
}

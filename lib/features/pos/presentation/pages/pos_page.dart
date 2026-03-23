import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/loyalty/data/loyalty_service.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/features/pos/services/invoice_ticket_service.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import '../widgets/camera_scanner_dialog.dart';

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _posService = PosService();
  final _productRepo = ProductRepository();
  final List<PosCartItem> _cart = [];
  List<Product> _products = [];
  String _searchQuery = '';
  String _searchDebounced = '';
  String _paymentMode = AppConstants.paymentModes.first;
  bool _loading = true;
  bool _validating = false;
  final _promoCodeController = TextEditingController();
  final _searchController = TextEditingController();
  final _scanController = TextEditingController();
  final _scanFocusNode = FocusNode();
  double _discountValue = 0;
  String _discountType = 'pct';
  int? _clientId;
  List<Client> _clients = [];
  int _loyaltyPointsRedeemed = 0;
  double _loyaltyDiscountAmount = 0;

  @override
  void initState() {
    super.initState();
    _loadProducts('');
    _loadClients();
  }

  Future<void> _loadClients() async {
    _clients = await ClientRepository().getAllClients();
    setState(() {});
  }

  Future<void> _loadProducts(String query) async {
    setState(() => _loading = true);
    final list = await _productRepo.searchProductsSql(query, limit: 100);
    if (mounted) {
      setState(() {
        _products = list;
        _loading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchQuery = value;
    setState(() {});
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && _searchQuery == value && _searchDebounced != value) {
        _searchDebounced = value;
        _loadProducts(value);
      }
    });
  }

  void _addToCart(Product p, {int qty = 1}) {
    setState(() {
      final existing = _cart.indexWhere((c) => c.productId == p.id);
      if (existing >= 0) {
        _cart[existing].qty += qty;
      } else {
        _cart.add(PosCartItem(
          productId: p.id,
          ref: p.ref,
          designation: p.designation,
          unitPrice: p.salePriceTtc,
          qty: qty,
        ));
      }
    });
  }

  void _updateCartQty(int index, int delta) {
    setState(() {
      _cart[index].qty += delta;
      if (_cart[index].qty <= 0) _cart.removeAt(index);
    });
  }

  double get _total {
    double t = _cart.fold(0, (sum, item) => sum + item.unitPrice * item.qty);
    if (_discountType == 'pct' && _discountValue > 0) {
      t *= (1 - _discountValue / 100);
    } else if (_discountType == 'fixed' && _discountValue > 0) {
      t -= _discountValue;
    }
    t -= _loyaltyDiscountAmount;
    return t.clamp(0.0, double.infinity);
  }

  Client? get _selectedClient {
    if (_clientId == null) return null;
    for (final c in _clients) {
      if (c.id == _clientId) return c;
    }
    return null;
  }

  @override
  void dispose() {
    _promoCodeController.dispose();
    _searchController.dispose();
    _scanController.dispose();
    _scanFocusNode.dispose();
    super.dispose();
  }

  Future<void> _handleScanCode(String raw) async {
    final code = raw.trim();
    if (code.isEmpty) return;
    final startedAt = DateTime.now();
    final product = await _productRepo.getProductByScanCode(code);
    final elapsed = DateTime.now().difference(startedAt).inMilliseconds;
    if (!mounted) return;

    if (product == null) {
      SystemSound.play(SystemSoundType.alert);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produit introuvable pour ce code.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    _addToCart(product);
    SystemSound.play(SystemSoundType.click);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            '${product.designation} ajouté (${CurrencyFormatter.formatXaf(product.salePriceTtc)}) • ${elapsed}ms'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _showCameraFallbackDialog() async {
    // Real camera scanning only on mobile platforms supported by the plugin.
    if (Platform.isAndroid || Platform.isIOS) {
      final code = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => const CameraScannerDialog(),
      );
      if (code != null && code.trim().isNotEmpty) {
        await _handleScanCode(code);
      }
      _scanFocusNode.requestFocus();
      return;
    }

    final tempController = TextEditingController();
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Scan caméra (fallback)'),
        content: TextField(
          controller: tempController,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Code scanné',
            hintText: 'EAN-13 / Code128 / QR payload',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(tempController.text),
            child: const Text('Valider'),
          ),
        ],
      ),
    );
    tempController.dispose();
    if (code != null && code.trim().isNotEmpty) {
      await _handleScanCode(code);
      _scanFocusNode.requestFocus();
    }
  }

  Future<void> _showRedeemLoyaltyDialog() async {
    final client = _selectedClient;
    if (client == null || client.loyaltyPoints <= 0) return;
    final loyaltyService = LoyaltyService();
    final maxDiscount = await loyaltyService.maxDiscountFromPoints(client.loyaltyPoints);
    if (!mounted) return;
    final subtotal = _cart.fold(0.0, (sum, item) => sum + item.unitPrice * item.qty);
    double effectiveSubtotal = subtotal;
    if (_discountType == 'pct' && _discountValue > 0) {
      effectiveSubtotal *= (1 - _discountValue / 100);
    } else if (_discountType == 'fixed' && _discountValue > 0) {
      effectiveSubtotal -= _discountValue;
    }
    final maxUsable = maxDiscount.clamp(0.0, effectiveSubtotal);
    final pointsCtrl = TextEditingController();
    int pointsToUse = 0;
    double discountAmount = 0;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void updateFromPoints(String v) {
            final p = int.tryParse(v) ?? 0;
            pointsToUse = p.clamp(0, client.loyaltyPoints);
            if (client.loyaltyPoints > 0) {
              discountAmount = (pointsToUse / client.loyaltyPoints * maxDiscount)
                  .clamp(0.0, maxUsable);
            } else {
              discountAmount = 0;
            }
            setDialogState(() {});
          }
          return AlertDialog(
            title: const Text('Utiliser les points fidélité'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${client.name} : ${client.loyaltyPoints} points'),
                Text(
                  'Max. ${CurrencyFormatter.formatXaf(maxUsable)} de réduction',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: pointsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Points à utiliser',
                    hintText: '0',
                  ),
                  onChanged: updateFromPoints,
                ),
                if (pointsToUse > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Réduction: ${CurrencyFormatter.formatXaf(discountAmount)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Annuler'),
              ),
              FilledButton(
                onPressed: pointsToUse > 0
                    ? () => Navigator.pop(ctx, true)
                    : null,
                child: const Text('Appliquer'),
              ),
            ],
          );
        },
      ),
    );
    pointsCtrl.dispose();
    if (result == true && mounted) {
      setState(() {
        _loyaltyPointsRedeemed = pointsToUse;
        _loyaltyDiscountAmount = discountAmount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$pointsToUse pts utilisés - ${CurrencyFormatter.formatXaf(discountAmount)} de réduction',
          ),
        ),
      );
    }
  }

  Future<void> _applyPromo() async {
    final code = _promoCodeController.text.trim();
    if (code.isEmpty) return;
    final promo = await PromotionRepository().getByCode(code);
    if (promo == null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Code promo invalide ou expiré')),
      );
      return;
    }
    if (promo != null && mounted) {
      setState(() {
        _discountType = promo.type;
        _discountValue = promo.value;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Promo appliquée: ${promo.code}')),
      );
    }
  }

  Future<void> _validateSale() async {
    if (_cart.isEmpty) return;

    setState(() => _validating = true);
    final cartCopy = _cart.map((c) => PosCartItem(
      productId: c.productId,
      ref: c.ref,
      designation: c.designation,
      unitPrice: c.unitPrice,
      qty: c.qty,
    )).toList();
    final result = await _posService.validateSale(
      items: _cart,
      paymentMode: _paymentMode,
      clientId: _clientId,
      discountValue: _discountValue,
      discountType: _discountType,
    );
    setState(() => _validating = false);

    if (!mounted) return;
    if (result.success) {
      setState(() => _cart.clear());
      final userName = ref.read(authNotifierProvider).valueOrNull?.login ?? 'Utilisateur';
      final totalTtc = result.totalTtc ?? 0;
      final totalHt = result.totalHt ?? (totalTtc / (1 + AppConstants.defaultVatRate));
      final tvaAmount = result.tvaAmount ?? (totalTtc - totalHt);
      if (mounted) {
        final printTicket = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Vente validée'),
            content: Text(
              'Facture ${result.invoiceNumber}\nTotal: ${CurrencyFormatter.formatXaf(totalTtc)}\n\nImprimer le ticket ?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Non'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Imprimer'),
              ),
            ],
          ),
        );
        if (printTicket == true) {
          if (!mounted) return;
          await InvoiceTicketService().printInvoice(
            invoiceNumber: result.invoiceNumber!,
            totalTtc: totalTtc,
            totalHt: totalHt,
            tvaAmount: tvaAmount,
            paymentMode: _paymentMode,
            userName: userName,
            items: cartCopy,
            createdAt: DateTime.now(),
          );
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Vente validée - ${result.invoiceNumber} - ${CurrencyFormatter.formatXaf(totalTtc)}',
            ),
            backgroundColor: Colors.green,
          ),
        );
        if (_clientId != null && result.saleId != null) {
          final points = await LoyaltyService().pointsToEarn(totalTtc);
          if (points > 0) {
            await LoyaltyService().earnPoints(
              clientId: _clientId!,
              points: points,
              amount: totalTtc,
              saleId: result.saleId!,
            );
          }
        }
        if (_loyaltyPointsRedeemed > 0 && _clientId != null) {
          await LoyaltyService().redeemPoints(
            clientId: _clientId!,
            points: _loyaltyPointsRedeemed,
            discountAmount: _loyaltyDiscountAmount,
          );
        }
        setState(() {
          _discountValue = 0;
          _discountType = 'pct';
          _promoCodeController.clear();
          _loyaltyPointsRedeemed = 0;
          _loyaltyDiscountAmount = 0;
        });
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? 'Erreur'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Point de vente',
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _scanController,
                        focusNode: _scanFocusNode,
                        autofocus: true,
                        onSubmitted: (v) async {
                          await _handleScanCode(v);
                          _scanController.clear();
                          _scanFocusNode.requestFocus();
                        },
                        decoration: InputDecoration(
                          hintText: 'Scanner code-barres / QR puis Entrée',
                          prefixIcon: const Icon(Icons.qr_code_scanner),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.photo_camera_outlined),
                            tooltip: 'Fallback caméra',
                            onPressed: _showCameraFallbackDialog,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: 'Rechercher un produit...',
                          prefixIcon: const Icon(Icons.search),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Mode caisse: scan continu actif (lookup cible < 100ms).',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : GridView.builder(
                          padding: const EdgeInsets.all(16),
                          cacheExtent: 500,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.8,
                          ),
                          itemCount: _products.length,
                          itemBuilder: (context, i) {
                            final p = _products[i];
                            return _ProductCard(
                              product: p,
                              onTap: () => _addToCart(p),
                              onStockWarning: p.qtyStock <= p.thresholdAlert,
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          Container(
            width: 380,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              border: Border(
                left: BorderSide(color: Theme.of(context).dividerColor),
              ),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Panier',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                Expanded(
                  child: _cart.isEmpty
                      ? Center(
                          child: Text(
                            'Panier vide',
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _cart.length,
                          itemBuilder: (context, i) {
                            final item = _cart[i];
                            return ListTile(
                              title: Text(item.designation),
                              subtitle: Text(
                                '${item.qty} x ${CurrencyFormatter.formatXaf(item.unitPrice)}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove, size: 20),
                                    onPressed: () => _updateCartQty(i, -1),
                                  ),
                                  Text('${item.qty}'),
                                  IconButton(
                                    icon: const Icon(Icons.add, size: 20),
                                    onPressed: () => _updateCartQty(i, 1),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatXaf(item.total),
                                    style:
                                        const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<int>(
                    // ignore: deprecated_member_use
                    value: _clientId,
                    decoration: const InputDecoration(
                      labelText: 'Client (optionnel)',
                      isDense: true,
                    ),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('-- Aucun --')),
                      ..._clients.map((c) => DropdownMenuItem(
                            value: c.id,
                            child: Text('${c.name}${c.loyaltyPoints > 0 ? ' (${c.loyaltyPoints} pts)' : ''}'),
                          )),
                    ],
                    onChanged: (v) => setState(() => _clientId = v),
                  ),
                ),
                if (_selectedClient != null && _selectedClient!.loyaltyPoints > 0) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(Icons.stars, size: 18, color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: 8),
                        Text(
                          '${_selectedClient!.loyaltyPoints} pts • ${_loyaltyPointsRedeemed > 0 ? '${CurrencyFormatter.formatXaf(_loyaltyDiscountAmount)} appliqué' : 'Non utilisés'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Spacer(),
                        if (_loyaltyPointsRedeemed > 0)
                          TextButton(
                            onPressed: () => setState(() {
                              _loyaltyPointsRedeemed = 0;
                              _loyaltyDiscountAmount = 0;
                            }),
                            child: const Text('Retirer'),
                          )
                        else
                          FilledButton.tonal(
                            onPressed: _showRedeemLoyaltyDialog,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.card_giftcard, size: 18),
                                SizedBox(width: 8),
                                Text('Utiliser les points'),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          decoration: const InputDecoration(
                            labelText: 'Code promo',
                            hintText: 'PROMO10',
                          ),
                          controller: _promoCodeController,
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: _applyPromo,
                        child: const Text('Appliquer'),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: DropdownButtonFormField<String>(
                    // ignore: deprecated_member_use
                    value: _paymentMode,
                    decoration: const InputDecoration(labelText: 'Mode de paiement'),
                    items: AppConstants.paymentModes
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(_paymentModeLabel(m)),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _paymentMode = v ?? 'especes'),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primaryContainer,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total TTC',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            CurrencyFormatter.formatXaf(_total),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: (_cart.isEmpty || _validating)
                              ? null
                              : _validateSale,
                          child: _validating
                              ? const SizedBox(
                                  height: 24,
                                  width: 24,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Text('Valider la vente'),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _paymentModeLabel(String mode) {
    switch (mode) {
      case 'especes':
        return 'Espèces';
      case 'mtn_momo':
        return 'MTN Mobile Money';
      case 'orange_money':
        return 'Orange Money';
      case 'virement':
        return 'Virement bancaire';
      case 'credit':
        return 'Crédit';
      default:
        return mode;
    }
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onTap,
    this.onStockWarning = false,
  });
  final Product product;
  final VoidCallback onTap;
  final bool onStockWarning;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: product.qtyStock > 0 ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (onStockWarning)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Stock: ${product.qtyStock}',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                    ),
                  ),
                )
              else
                const SizedBox(height: 16),
              Icon(
                Icons.shopping_bag,
                size: 40,
                color: product.qtyStock > 0 ? Colors.grey[600] : Colors.grey[400],
              ),
              const SizedBox(height: 8),
              Text(
                product.designation,
                style: Theme.of(context).textTheme.titleSmall,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                CurrencyFormatter.formatXaf(product.salePriceTtc),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';
import 'package:electradesk/features/loyalty/data/loyalty_service.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/features/pos/services/invoice_ticket_service.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';

import '../widgets/camera_scanner_dialog.dart';

class PosPage extends ConsumerStatefulWidget {
  const PosPage({super.key});

  @override
  ConsumerState<PosPage> createState() => _PosPageState();
}

class _PosPageState extends ConsumerState<PosPage> {
  final _posService = PosService();
  final _productRepo = ProductRepository();
  final _ticketService = InvoiceTicketService();
  final List<PosCartItem> _cart = [];

  List<Product> _products = [];
  List<Client> _clients = [];

  String _searchQuery = '';
  String _searchDebounced = '';
  String _paymentMode = AppConstants.paymentModes.first;
  List<({String mode, double amount})> _payments = const [];
  double? _cashReceived;
  DateTime? _creditDueDate;

  bool _loading = true;
  bool _validating = false;

  final _promoCodeController = TextEditingController();
  final _searchController = TextEditingController();
  final _scanController = TextEditingController();
  final _scanFocusNode = FocusNode();

  double _discountValue = 0;
  String _discountType = 'pct';
  int? _clientId;
  int _loyaltyPointsRedeemed = 0;
  double _loyaltyDiscountAmount = 0;

  @override
  void initState() {
    super.initState();
    _loadProducts('');
    _loadClients();
  }

  @override
  void dispose() {
    _promoCodeController.dispose();
    _searchController.dispose();
    _scanController.dispose();
    _scanFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadClients() async {
    _clients = await ClientRepository().getAllClients();
    if (mounted) setState(() {});
  }

  Future<void> _loadProducts(String query) async {
    setState(() => _loading = true);
    final list = await _productRepo.searchProductsSql(query, limit: 100);
    if (!mounted) return;
    setState(() {
      _products = list;
      _loading = false;
    });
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

  void _addToCart(Product product, {int qty = 1}) {
    setState(() {
      final existing = _cart.indexWhere((c) => c.productId == product.id);
      if (existing >= 0) {
        _cart[existing].qty += qty;
      } else {
        _cart.add(
          PosCartItem(
            productId: product.id,
            ref: product.ref,
            designation: product.designation,
            unitPrice: product.salePriceTtc,
            qty: qty,
          ),
        );
      }
    });
  }

  void _updateCartQty(int index, int delta) {
    setState(() {
      _cart[index].qty += delta;
      if (_cart[index].qty <= 0) _cart.removeAt(index);
    });
  }

  double get _subtotal =>
      _cart.fold(0, (sum, item) => sum + item.unitPrice * item.qty);

  double get _total {
    var total = _subtotal;
    if (_discountType == 'pct' && _discountValue > 0) {
      total *= (1 - _discountValue / 100);
    } else if (_discountType == 'fixed' && _discountValue > 0) {
      total -= _discountValue;
    }
    total -= _loyaltyDiscountAmount;
    return total.clamp(0.0, double.infinity);
  }

  String _paymentSummary(AppLocalizations l10n) {
    final lines = _payments.isEmpty
        ? <({String mode, double amount})>[
            (mode: _paymentMode, amount: _total),
          ]
        : _payments;
    return lines
        .map(
          (p) => '${_paymentModeLabel(p.mode, l10n)}: ${CurrencyFormatter.formatXaf(p.amount)}',
        )
        .join(' • ');
  }

  double get _cashPaid {
    final lines = _payments.isEmpty
        ? <({String mode, double amount})>[
            (mode: _paymentMode, amount: _total),
          ]
        : _payments;
    return lines
        .where((p) => p.mode == 'especes')
        .fold<double>(0, (s, p) => s + p.amount);
  }

  double get _changeDue {
    final received = _cashReceived ?? 0;
    return (received - _cashPaid).clamp(0.0, double.infinity);
  }

  Client? get _selectedClient {
    if (_clientId == null) return null;
    for (final c in _clients) {
      if (c.id == _clientId) return c;
    }
    return null;
  }

  Future<void> _handleScanCode(String raw) async {
    final l10n = AppLocalizations.of(context)!;
    final code = raw.trim();
    if (code.isEmpty) return;

    final startedAt = DateTime.now();
    final product = await _productRepo.getProductByScanCode(code);
    final elapsed = DateTime.now().difference(startedAt).inMilliseconds;
    if (!mounted) return;

    if (product == null) {
      SystemSound.play(SystemSoundType.alert);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.posScanNotFound),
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
          l10n.posScanAdded(
            product.designation,
            CurrencyFormatter.formatXaf(product.salePriceTtc),
            elapsed,
          ),
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> _showCameraFallbackDialog() async {
    final l10n = AppLocalizations.of(context)!;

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
        title: Text(l10n.posCameraFallback),
        content: AppTextField(
          controller: tempController,
          autofocus: true,
          decoration: InputDecoration(
            labelText: l10n.posScannedCode,
            hintText: 'EAN-13 / Code128 / QR payload',
          ),
          onSubmitted: (v) => Navigator.of(ctx).pop(v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(tempController.text),
            child: Text(l10n.validate),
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
    final l10n = AppLocalizations.of(context)!;
    final client = _selectedClient;
    if (client == null || client.loyaltyPoints <= 0) return;

    final loyaltyService = LoyaltyService();
    final maxDiscount =
        await loyaltyService.maxDiscountFromPoints(client.loyaltyPoints);

    if (!mounted) return;

    final maxUsable = maxDiscount.clamp(0.0, _total);
    final pointsCtrl = TextEditingController();
    var pointsToUse = 0;
    var discountAmount = 0.0;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          void updateFromPoints(String value) {
            final points = int.tryParse(value) ?? 0;
            pointsToUse = points.clamp(0, client.loyaltyPoints);
            if (client.loyaltyPoints > 0) {
              discountAmount =
                  (pointsToUse / client.loyaltyPoints * maxDiscount)
                      .clamp(0.0, maxUsable);
            } else {
              discountAmount = 0;
            }
            setDialogState(() {});
          }

          return AlertDialog(
            title: Text(l10n.loyalty),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.posClientPoints(client.name, client.loyaltyPoints)),
                Text(
                  l10n.posMaxDiscount(CurrencyFormatter.formatXaf(maxUsable)),
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: pointsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: l10n.posPointsToUse,
                    hintText: '0',
                  ),
                  onChanged: updateFromPoints,
                ),
                if (pointsToUse > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      l10n.posDiscountAmount(
                        CurrencyFormatter.formatXaf(discountAmount),
                      ),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: pointsToUse > 0 ? () => Navigator.pop(ctx, true) : null,
                child: Text(l10n.validate),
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
            l10n.posPointsApplied(
              pointsToUse,
              CurrencyFormatter.formatXaf(discountAmount),
            ),
          ),
        ),
      );
    }
  }

  Future<void> _applyPromo() async {
    final l10n = AppLocalizations.of(context)!;
    final code = _promoCodeController.text.trim();
    if (code.isEmpty) return;

    final promo = await PromotionRepository().getByCode(code);
    if (!mounted) return;

    if (promo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.posPromoInvalid)),
      );
      return;
    }

    setState(() {
      _discountType = promo.type;
      _discountValue = promo.value;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.posPromoApplied(promo.code))),
    );
  }

  Future<void> _editPayments() async {
    final l10n = AppLocalizations.of(context)!;
    if (_cart.isEmpty) return;

    final modes = AppConstants.paymentModes;
    final current = _payments.isEmpty
        ? <({String mode, double amount})>[
            (mode: _paymentMode, amount: _total),
          ]
        : List<({String mode, double amount})>.from(_payments);

    final ctrls = <String, TextEditingController>{
      for (final m in modes) m: TextEditingController(),
    };
    for (final p in current) {
      ctrls[p.mode]?.text = p.amount.toStringAsFixed(0);
    }
    final cashReceivedCtrl = TextEditingController(
      text: _cashReceived == null ? '' : _cashReceived!.toStringAsFixed(0),
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.posPaymentMode),
        content: SizedBox(
          width: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${l10n.posTotal}: ${CurrencyFormatter.formatXaf(_total)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              ...modes.map((m) {
                final label = _paymentModeLabel(m, l10n);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppTextField(
                    controller: ctrls[m]!,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: label,
                      hintText: '0',
                    ),
                  ),
                );
              }),
              const Divider(height: 16),
              AppTextField(
                controller: cashReceivedCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Espèces reçues',
                  hintText: '0',
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_outlined),
                title: const Text('Échéance crédit'), // l10n-exempt
                subtitle: Text(
                  _creditDueDate == null
                      ? 'Par défaut: +30 jours' // l10n-exempt
                      : _creditDueDate!.toLocal().toString().split(' ').first,
                ),
                trailing: TextButton(
                  onPressed: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      firstDate: DateTime.now().subtract(const Duration(days: 1)),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      initialDate:
                          _creditDueDate ?? DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null && mounted) {
                      setState(() => _creditDueDate = picked);
                    }
                  },
                  child: const Text('Choisir'), // l10n-exempt
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.validate),
          ),
        ],
      ),
    );

    for (final c in ctrls.values) {
      c.dispose();
    }
    final cashReceived = double.tryParse(cashReceivedCtrl.text.trim()) ?? 0;
    cashReceivedCtrl.dispose();
    if (ok != true) return;

    final next = <({String mode, double amount})>[];
    for (final m in modes) {
      final raw = ctrls[m]?.text ?? '';
      final amount = double.tryParse(raw) ?? 0;
      if (amount > 0) next.add((mode: m, amount: amount));
    }
    if (next.isEmpty) {
      setState(() {
        _payments = const [];
        _cashReceived = null;
      });
      return;
    }

    setState(() {
      _payments = next;
      _cashReceived = cashReceived > 0 ? cashReceived : null;
    });
  }

  Future<void> _validateSale() async {
    final l10n = AppLocalizations.of(context)!;
    if (_cart.isEmpty) return;

    setState(() => _validating = true);

    final cartCopy = _cart
        .map(
          (c) => PosCartItem(
            productId: c.productId,
            ref: c.ref,
            designation: c.designation,
            unitPrice: c.unitPrice,
            qty: c.qty,
          ),
        )
        .toList();

    final result = await _posService.validateSale(
      items: cartCopy,
      paymentMode: _paymentMode,
      payments: _payments.isEmpty ? null : _payments,
      creditDueDate: _creditDueDate,
      clientId: _clientId,
      discountValue: _discountValue,
      discountType: _discountType,
      loyaltyDiscountAmount: _loyaltyDiscountAmount,
    );

    setState(() => _validating = false);

    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.error ?? l10n.error),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final userName = ref.read(authNotifierProvider).valueOrNull?.login ?? 'User';
    final totalTtc = result.totalTtc ?? 0;
    final totalHt = result.totalHt ?? (totalTtc / (1 + AppConstants.defaultVatRate));
    final tvaAmount = result.tvaAmount ?? (totalTtc - totalHt);

    setState(() => _cart.clear());

    final printFormat = await showDialog<TicketPrintFormat>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.posSaleValidated),
        content: Text(
          l10n.posInvoiceSummary(
            result.invoiceNumber ?? '-',
            CurrencyFormatter.formatXaf(totalTtc),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(ctx, TicketPrintFormat.thermal),
            child: Text(l10n.posPrintThermal),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, TicketPrintFormat.a4),
            child: Text(l10n.posPrintA4),
          ),
        ],
      ),
    );

    if (printFormat != null && mounted) {
      await _openTicketPreview(
        format: printFormat,
        invoiceNumber: result.invoiceNumber!,
        totalTtc: totalTtc,
        totalHt: totalHt,
        tvaAmount: tvaAmount,
        userName: userName,
        items: cartCopy,
      );
    }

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

    if (!mounted) return;
    setState(() {
      _discountValue = 0;
      _discountType = 'pct';
      _promoCodeController.clear();
      _loyaltyPointsRedeemed = 0;
      _loyaltyDiscountAmount = 0;
      _cashReceived = null;
      _creditDueDate = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.green,
        content: Text(
          l10n.posSaleDone(
            result.invoiceNumber ?? '-',
            CurrencyFormatter.formatXaf(totalTtc),
          ),
        ),
      ),
    );
  }

  Future<String?> _readSetting(String key) async {
    final db = getIt<AppDatabase>();
    final setting =
        await (db.select(db.settings)..where((s) => s.key.equals(key)))
            .getSingleOrNull();
    return setting?.value;
  }

  Future<void> _openTicketPreview({
    required TicketPrintFormat format,
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String userName,
    required List<PosCartItem> items,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final preferredPrinterName = await _readSetting(
      format == TicketPrintFormat.thermal
          ? 'thermal_printer_name'
          : 'a4_printer_name',
    );

    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: SizedBox(
          width: 980,
          height: 760,
          child: Column(
            children: [
              ListTile(
                title: Text(
                  format == TicketPrintFormat.thermal
                      ? l10n.posPrintThermal
                      : l10n.posPrintA4,
                ),
                subtitle: Text(
                  preferredPrinterName == null || preferredPrinterName.isEmpty
                      ? l10n.posNoDefaultPrinter
                      : l10n.posDefaultPrinter(preferredPrinterName),
                ),
                trailing: FilledButton.icon(
                  onPressed: () async {
                    await _ticketService.printInvoice(
                      invoiceNumber: invoiceNumber,
                      totalTtc: totalTtc,
                      totalHt: totalHt,
                      tvaAmount: tvaAmount,
                      paymentMode: _paymentMode,
                      paymentDetails: _payments.isEmpty ? null : _paymentSummary(l10n),
                      userName: userName,
                      items: items,
                      createdAt: DateTime.now(),
                      format: format,
                      preferredPrinterName: preferredPrinterName,
                    );
                  },
                  icon: const Icon(Icons.print_rounded),
                  label: Text(l10n.posPrintTicket),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: PdfPreview(
                  canChangePageFormat: false,
                  canChangeOrientation: false,
                  canDebug: false,
                  build: (_) async => _ticketService.buildInvoicePdfBytes(
                    invoiceNumber: invoiceNumber,
                    totalTtc: totalTtc,
                    totalHt: totalHt,
                    tvaAmount: tvaAmount,
                    paymentMode: _paymentMode,
                    paymentDetails: _payments.isEmpty ? null : _paymentSummary(l10n),
                    userName: userName,
                    items: items,
                    createdAt: DateTime.now(),
                    format: format,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.pointOfSale,
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              children: [
                PageSectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PageHeader(
                        title: l10n.pointOfSale,
                        subtitle: l10n.posScanModeActive,
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _scanController,
                        focusNode: _scanFocusNode,
                        autofocus: true,
                        onSubmitted: (value) async {
                          await _handleScanCode(value);
                          _scanController.clear();
                          _scanFocusNode.requestFocus();
                        },
                        decoration: InputDecoration(
                          hintText: l10n.posScanHint,
                          prefixIcon: const Icon(Icons.qr_code_scanner),
                          suffixIcon: IconButton(
                            icon: const Icon(Icons.photo_camera_outlined),
                            tooltip: l10n.posCameraFallback,
                            onPressed: _showCameraFallbackDialog,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        decoration: InputDecoration(
                          hintText: l10n.searchProduct,
                          prefixIcon: const Icon(Icons.search),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _products.isEmpty
                          ? EmptyStatePanel(
                              icon: Icons.inventory_2_rounded,
                              title: l10n.noProduct,
                            )
                          : GridView.builder(
                              padding: const EdgeInsets.all(8),
                              cacheExtent: 500,
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 0.86,
                              ),
                              itemCount: _products.length,
                              itemBuilder: (context, i) {
                                final product = _products[i];
                                return _ProductCard(
                                  product: product,
                                  onTap: () => _addToCart(product),
                                  onStockWarning:
                                      product.qtyStock <= product.thresholdAlert,
                                );
                              },
                            ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 390,
            child: PageSectionCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.cart,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        MetricTile(
                          title: l10n.salesCount(_cart.length),
                          value: CurrencyFormatter.formatXaf(_total),
                          icon: Icons.shopping_cart_checkout,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _cart.isEmpty
                        ? Center(child: Text(l10n.emptyCart))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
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
                                      icon: const Icon(Icons.remove, size: 18),
                                      onPressed: () => _updateCartQty(i, -1),
                                    ),
                                    Text('${item.qty}'), // l10n-exempt
                                    IconButton(
                                      icon: const Icon(Icons.add, size: 18),
                                      onPressed: () => _updateCartQty(i, 1),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      CurrencyFormatter.formatXaf(item.total),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        DropdownButtonFormField<int?>(
                          initialValue: _clientId,
                          decoration: InputDecoration(
                            labelText: l10n.optionalClient,
                            isDense: true,
                          ),
                          items: [
                            DropdownMenuItem<int?>(
                              value: null,
                              child: Text(l10n.noClientOption),
                            ),
                            ..._clients.map(
                              (c) => DropdownMenuItem<int?>(
                                value: c.id,
                                child: Text(
                                  l10n.posClientOption(
                                    c.name,
                                    c.loyaltyPoints > 0
                                        ? l10n.posPointsSuffix(c.loyaltyPoints)
                                        : '',
                                  ),
                                ),
                              ),
                            ),
                          ],
                          onChanged: (v) => setState(() => _clientId = v),
                        ),
                        if (_selectedClient != null &&
                            _selectedClient!.loyaltyPoints > 0) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Icon(
                                Icons.stars,
                                size: 18,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _loyaltyPointsRedeemed > 0
                                      ? l10n.posLoyaltyApplied(
                                          _selectedClient!.loyaltyPoints,
                                          CurrencyFormatter.formatXaf(
                                            _loyaltyDiscountAmount,
                                          ),
                                        )
                                      : l10n.posLoyaltyUnused(
                                          _selectedClient!.loyaltyPoints,
                                        ),
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              if (_loyaltyPointsRedeemed > 0)
                                TextButton(
                                  onPressed: () => setState(() {
                                    _loyaltyPointsRedeemed = 0;
                                    _loyaltyDiscountAmount = 0;
                                  }),
                                  child: Text(l10n.posRemove),
                                )
                              else
                                FilledButton.tonal(
                                  onPressed: _showRedeemLoyaltyDialog,
                                  child: Text(l10n.posUsePoints),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                decoration: InputDecoration(
                                  labelText: l10n.promoCode,
                                  hintText: 'PROMO10', // l10n-exempt
                                ),
                                controller: _promoCodeController,
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: _applyPromo,
                              child: Text(l10n.posApply),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _paymentMode,
                          decoration: InputDecoration(labelText: l10n.posPaymentMode),
                          items: AppConstants.paymentModes
                              .map(
                                (mode) => DropdownMenuItem(
                                  value: mode,
                                  child: Text(_paymentModeLabel(mode, l10n)),
                                ),
                              )
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _paymentMode = v ?? AppConstants.paymentModes.first),
                        ),
                        const SizedBox(height: 10),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.payments_outlined),
                          title: Text(l10n.posPaymentMode),
                          subtitle: Text(_paymentSummary(l10n)),
                          trailing: FilledButton.tonal(
                            onPressed: _editPayments,
                            child: Text(l10n.edit),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(l10n.posSubtotal),
                                  Text(CurrencyFormatter.formatXaf(_subtotal)),
                                ],
                              ),
                              if (_discountValue > 0 || _loyaltyDiscountAmount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(l10n.posDiscount),
                                    Text(
                                      '- ${CurrencyFormatter.formatXaf((_subtotal - _total).clamp(0, double.infinity))}',
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    l10n.posTotal,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    CurrencyFormatter.formatXaf(_total),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w800),
                                  ),
                                ],
                              ),
                              if (_cashPaid > 0 && (_cashReceived ?? 0) > 0) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text('Rendu'), // l10n-exempt
                                    Text(CurrencyFormatter.formatXaf(_changeDue)),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: (_cart.isEmpty || _validating)
                                ? null
                                : _validateSale,
                            child: _validating
                                ? const SizedBox(
                                    height: 22,
                                    width: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(l10n.validateSale),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _paymentModeLabel(String mode, AppLocalizations l10n) {
    switch (mode) {
      case 'especes':
        return l10n.posPaymentCash;
      case 'mtn_momo':
        return l10n.posPaymentMomo;
      case 'orange_money':
        return l10n.posPaymentOrange;
      case 'virement':
        return l10n.posPaymentTransfer;
      case 'credit':
        return l10n.posPaymentCredit;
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
    final colorScheme = Theme.of(context).colorScheme;

    return PageSectionCard(
      padding: const EdgeInsets.all(10),
      child: InkWell(
        onTap: product.qtyStock > 0 ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: onStockWarning
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Stock: ${product.qtyStock}',
                        style: const TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    )
                  : const SizedBox(height: 18),
            ),
            Icon(
              Icons.shopping_bag,
              size: 38,
              color: product.qtyStock > 0
                  ? colorScheme.primary
                  : colorScheme.outline.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 8),
            Text(
              product.designation,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .titleSmall
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              CurrencyFormatter.formatXaf(product.salePriceTtc),
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

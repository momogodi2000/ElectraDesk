import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';

class ProductFormDialog extends StatefulWidget {
  const ProductFormDialog({super.key, this.product});

  final Product? product;

  @override
  State<ProductFormDialog> createState() => _ProductFormDialogState();
}

class _ProductFormDialogState extends State<ProductFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _repo = ProductRepository();
  final _designationController = TextEditingController();
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _qrCodeController = TextEditingController();
  final _colorController = TextEditingController();
  final _specsController = TextEditingController();
  final _purchasePriceController = TextEditingController();
  final _salePriceController = TextEditingController();
  final _qtyController = TextEditingController(text: '0');
  final _thresholdController = TextEditingController(text: '5');

  int? _categoryId;
  String _status = 'actif';
  bool _isPublic = false;
  bool _loading = false;
  String? _ref;

  @override
  void initState() {
    super.initState();
    if (widget.product != null) {
      final p = widget.product!;
      _designationController.text = p.designation;
      _brandController.text = p.brand;
      _modelController.text = p.model;
      _barcodeController.text = p.barcode ?? '';
      _qrCodeController.text = p.qrCode ?? '';
      _colorController.text = p.color ?? '';
      _specsController.text = p.specs ?? '';
      _purchasePriceController.text = p.purchasePriceHt.toString();
      _salePriceController.text = p.salePriceTtc.toString();
      _qtyController.text = p.qtyStock.toString();
      _thresholdController.text = p.thresholdAlert.toString();
      _categoryId = p.categoryId;
      _status = p.status;
      _ref = p.ref;
      _isPublic = p.isPublic == 1;
    } else {
      _loadRef();
    }
    _loadCategories();
  }

  Future<void> _loadRef() async {
    _ref = await _repo.generateProductRef();
    _barcodeController.text = await _repo.generateUniqueBarcode();
    _qrCodeController.text =
        await _repo.generateQrCodePayload(ref: _ref ?? 'UNKNOWN');
    setState(() {});
  }

  List<Category> _categories = [];

  Future<void> _loadCategories() async {
    _categories = await _repo.getCategories();
    if (_categoryId == null && _categories.isNotEmpty) {
      _categoryId = _categories.first.id;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _designationController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _barcodeController.dispose();
    _qrCodeController.dispose();
    _colorController.dispose();
    _specsController.dispose();
    _purchasePriceController.dispose();
    _salePriceController.dispose();
    _qtyController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  double get _purchasePrice =>
      double.tryParse(_purchasePriceController.text) ?? 0;
  double get _salePrice => double.tryParse(_salePriceController.text) ?? 0;

  double get _marginPct {
    if (_purchasePrice <= 0) return 0;
    return ((_salePrice - _purchasePrice) / _purchasePrice) * 100;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    try {
      final now = DateTime.now();
      if (widget.product != null) {
        await _repo.updateProduct(
          widget.product!.copyWith(
            designation: _designationController.text.trim(),
            brand: _brandController.text.trim(),
            model: _modelController.text.trim(),
            barcode: _barcodeController.text.trim().isEmpty
                ? const Value.absent()
                : Value(_barcodeController.text.trim()),
            qrCode: _qrCodeController.text.trim().isEmpty
                ? const Value.absent()
                : Value(_qrCodeController.text.trim()),
            color: _colorController.text.trim().isEmpty
                ? const Value.absent()
                : Value(_colorController.text.trim()),
            specs: _specsController.text.trim().isEmpty
                ? const Value.absent()
                : Value(_specsController.text.trim()),
            purchasePriceHt: _purchasePrice,
            salePriceTtc: _salePrice,
            marginPct: _marginPct,
            qtyStock: int.tryParse(_qtyController.text) ?? 0,
            thresholdAlert: int.tryParse(_thresholdController.text) ?? 5,
            categoryId: Value(_categoryId),
            status: _status,
            isPublic: _isPublic ? 1 : 0,
            updatedAt: now,
          ),
        );
      } else {
        await _repo.insertProduct(
          ProductsCompanion.insert(
            ref: _ref ?? await _repo.generateProductRef(),
            designation: _designationController.text.trim(),
            brand: _brandController.text.trim(),
            model: _modelController.text.trim(),
            barcode: Value(
                _barcodeController.text.trim().isEmpty ? null : _barcodeController.text.trim()),
            qrCode: Value(
                _qrCodeController.text.trim().isEmpty ? null : _qrCodeController.text.trim()),
            color: Value(_colorController.text.trim().isEmpty
                ? null
                : _colorController.text.trim()),
            specs: Value(_specsController.text.trim().isEmpty
                ? null
                : _specsController.text.trim()),
            purchasePriceHt: _purchasePrice,
            salePriceTtc: _salePrice,
            marginPct: _marginPct,
            qtyStock: int.tryParse(_qtyController.text) ?? 0,
            thresholdAlert: int.tryParse(_thresholdController.text) ?? 5,
            supplierIds: const Value.absent(),
            entryDate: now,
            status: _status,
            isPublic: Value(_isPublic ? 1 : 0),
            createdAt: now,
            updatedAt: now,
            categoryId: Value(_categoryId),
          ),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product != null ? 'Modifier le produit' : 'Nouveau produit'),
      content: SizedBox(
        width: 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_ref != null)
                  ListTile(
                    title: const Text('Référence'),
                    subtitle: Text(_ref!, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                TextFormField(
                  controller: _designationController,
                  decoration: const InputDecoration(labelText: 'Désignation *'),
                  validator: (v) => (v == null || v.isEmpty) ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  // ignore: deprecated_member_use
                  value: _categoryId,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                  items: _categories
                      .map((c) => DropdownMenuItem(value: c.id, child: Text(c.name)))
                      .toList(),
                  onChanged: (v) => setState(() => _categoryId = v),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Afficher dans le catalogue public'), // l10n-exempt
                  value: _isPublic,
                  onChanged: (v) => setState(() => _isPublic = v),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _brandController,
                        decoration: const InputDecoration(labelText: 'Marque'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _modelController,
                        decoration: const InputDecoration(labelText: 'Modèle'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _barcodeController,
                        decoration: const InputDecoration(labelText: 'Code-barres (EAN-13)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: 'Générer',
                      onPressed: () async {
                        _barcodeController.text = await _repo.generateUniqueBarcode();
                        _qrCodeController.text = await _repo.generateQrCodePayload(
                          ref: _ref ?? await _repo.generateProductRef(),
                        );
                        if (mounted) setState(() {});
                      },
                      icon: const Icon(Icons.autorenew),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _qrCodeController,
                  decoration: const InputDecoration(labelText: 'QR payload (optionnel)'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _colorController,
                  decoration: const InputDecoration(labelText: 'Couleur'),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _specsController,
                  decoration: const InputDecoration(labelText: 'Spécifications'),
                  maxLines: 2,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _purchasePriceController,
                        decoration: const InputDecoration(labelText: 'Prix achat HT (FCFA)'),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _salePriceController,
                        decoration: const InputDecoration(labelText: 'Prix vente TTC (FCFA)'),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        validator: (v) => (v == null || v.isEmpty) ? 'Obligatoire' : null,
                      ),
                    ),
                  ],
                ),
                if (_purchasePrice > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Marge: ${_marginPct.toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        decoration: const InputDecoration(labelText: 'Quantité en stock'),
                        keyboardType: TextInputType.number,
                        validator: (v) => (v == null || v.isEmpty) ? 'Obligatoire' : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextFormField(
                        controller: _thresholdController,
                        decoration: const InputDecoration(labelText: 'Seuil alerte'),
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _status,
                  decoration: const InputDecoration(labelText: 'Statut'),
                  items: AppConstants.productStatuses
                      .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setState(() => _status = v ?? 'actif'),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _loading ? null : () => Navigator.of(context).pop(false),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: _loading ? null : _save,
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Enregistrer'),
        ),
      ],
    );
  }
}

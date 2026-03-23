import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';

class SupplierFormDialog extends StatefulWidget {
  const SupplierFormDialog({super.key, this.supplier});

  final Supplier? supplier;

  @override
  State<SupplierFormDialog> createState() => _SupplierFormDialogState();
}

class _SupplierFormDialogState extends State<SupplierFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _paymentTermsController;

  @override
  void initState() {
    super.initState();
    final s = widget.supplier;
    _nameController = TextEditingController(text: s?.name ?? '');
    _phoneController = TextEditingController(text: s?.phone ?? '');
    _emailController = TextEditingController(text: s?.email ?? '');
    _addressController = TextEditingController(text: s?.address ?? '');
    _paymentTermsController = TextEditingController(text: s?.paymentTerms ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _paymentTermsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.supplier == null ? l10n.newSupplier : l10n.editSupplier),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppTextField(
                  controller: _nameController,
                  decoration: InputDecoration(labelText: l10n.nameRequired),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? l10n.required : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phoneController,
                  decoration: InputDecoration(labelText: l10n.phone),
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _emailController,
                  decoration: InputDecoration(labelText: l10n.email),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _addressController,
                  decoration: InputDecoration(labelText: l10n.address),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _paymentTermsController,
                  decoration: InputDecoration(labelText: l10n.paymentTerms),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final now = DateTime.now();
              if (widget.supplier == null) {
                Navigator.pop(
                  context,
                  SuppliersCompanion.insert(
                    name: _nameController.text.trim(),
                    phone: Value(_phoneController.text.trim().isEmpty
                        ? null
                        : _phoneController.text.trim()),
                    email: Value(_emailController.text.trim().isEmpty
                        ? null
                        : _emailController.text.trim()),
                    address: Value(_addressController.text.trim().isEmpty
                        ? null
                        : _addressController.text.trim()),
                    paymentTerms: Value(
                        _paymentTermsController.text.trim().isEmpty
                            ? null
                            : _paymentTermsController.text.trim()),
                    createdAt: now,
                    updatedAt: now,
                  ),
                );
              } else {
                Navigator.pop(
                  context,
                  Supplier(
                    id: widget.supplier!.id,
                    name: _nameController.text.trim(),
                    phone: _phoneController.text.trim().isEmpty
                        ? null
                        : _phoneController.text.trim(),
                    email: _emailController.text.trim().isEmpty
                        ? null
                        : _emailController.text.trim(),
                    address: _addressController.text.trim().isEmpty
                        ? null
                        : _addressController.text.trim(),
                    paymentTerms: _paymentTermsController.text.trim().isEmpty
                        ? null
                        : _paymentTermsController.text.trim(),
                    createdAt: widget.supplier!.createdAt,
                    updatedAt: now,
                  ),
                );
              }
            }
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

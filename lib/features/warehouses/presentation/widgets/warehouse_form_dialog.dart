import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:electradesk/core/database/app_database.dart';

class WarehouseFormDialog extends StatefulWidget {
  const WarehouseFormDialog({super.key, this.warehouse});

  final Warehouse? warehouse;

  @override
  State<WarehouseFormDialog> createState() => _WarehouseFormDialogState();
}

class _WarehouseFormDialogState extends State<WarehouseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  bool _isDefault = false;

  @override
  void initState() {
    super.initState();
    final w = widget.warehouse;
    _nameController = TextEditingController(text: w?.name ?? '');
    _addressController = TextEditingController(text: w?.address ?? '');
    _isDefault = w?.isDefault == 1;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.warehouse == null ? 'Nouvel entrepôt' : 'Modifier',
      ),
      content: Form(
        key: _formKey,
        child: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Nom *'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Adresse'),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              SwitchListTile(
                title: const Text('Entrepôt par défaut'),
                value: _isDefault,
                onChanged: (v) => setState(() => _isDefault = v),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final w = widget.warehouse;
            if (w != null) {
              Navigator.pop(
                context,
                w.copyWith(
                  name: _nameController.text.trim(),
                  address: _addressController.text.trim().isEmpty
                      ? const Value.absent()
                      : Value(_addressController.text.trim()),
                  isDefault: _isDefault ? 1 : 0,
                ),
              );
            } else {
              Navigator.pop(
                context,
                WarehousesCompanion.insert(
                  name: _nameController.text.trim(),
                  address: Value(_addressController.text.trim().isEmpty
                      ? null
                      : _addressController.text.trim()),
                  isDefault: Value(_isDefault ? 1 : 0),
                ),
              );
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

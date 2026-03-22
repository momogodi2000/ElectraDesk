import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';

class ClientFormDialog extends ConsumerStatefulWidget {
  const ClientFormDialog({super.key, this.client});

  final Client? client;

  @override
  ConsumerState<ClientFormDialog> createState() => _ClientFormDialogState();
}

class _ClientFormDialogState extends ConsumerState<ClientFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _nifController;

  @override
  void initState() {
    super.initState();
    final c = widget.client;
    _nameController = TextEditingController(text: c?.name ?? '');
    _phoneController = TextEditingController(text: c?.phone ?? '');
    _emailController = TextEditingController(text: c?.email ?? '');
    _addressController = TextEditingController(text: c?.address ?? '');
    _nifController = TextEditingController(text: c?.nifCni ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _nifController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.client == null ? 'Nouveau client' : 'Modifier le client'),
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
                  decoration: const InputDecoration(labelText: 'Nom *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Requis' : null,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _phoneController,
                  decoration: const InputDecoration(labelText: 'Téléphone'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _emailController,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _addressController,
                  decoration: const InputDecoration(labelText: 'Adresse'),
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                AppTextField(
                  controller: _nifController,
                  decoration: const InputDecoration(labelText: 'NIF/CNI'),
                ),
              ],
            ),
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
            if (_formKey.currentState!.validate()) {
              final now = DateTime.now();
              if (widget.client == null) {
                Navigator.pop(
                  context,
                  ClientsCompanion.insert(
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
                    nifCni: Value(_nifController.text.trim().isEmpty
                        ? null
                        : _nifController.text.trim()),
                    createdAt: now,
                    updatedAt: now,
                  ),
                );
              } else {
                Navigator.pop(
                  context,
                  Client(
                    id: widget.client!.id,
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
                    nifCni: _nifController.text.trim().isEmpty
                        ? null
                        : _nifController.text.trim(),
                    loyaltyPoints: widget.client!.loyaltyPoints,
                    createdAt: widget.client!.createdAt,
                    updatedAt: now,
                  ),
                );
              }
            }
          },
          child: const Text('Enregistrer'),
        ),
      ],
    );
  }
}

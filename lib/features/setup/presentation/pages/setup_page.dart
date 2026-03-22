import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';

/// Initial setup page - creates first admin user when no users exist
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({super.key});

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _shopPhoneController = TextEditingController();
  final _shopEmailController = TextEditingController();
  final _shopNiuController = TextEditingController();
  final _adminNameController = TextEditingController();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _logoPath;

  @override
  void dispose() {
    _shopNameController.dispose();
    _shopAddressController.dispose();
    _shopPhoneController.dispose();
    _shopEmailController.dispose();
    _shopNiuController.dispose();
    _adminNameController.dispose();
    _loginController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> _handleSetup() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final db = getIt<AppDatabase>();
      final now = DateTime.now();

      final employeeId = await db.into(db.employees).insert(
            EmployeesCompanion.insert(
              name: _adminNameController.text.trim(),
              position: 'Administrateur',
              hireDate: now,
              createdAt: now,
              updatedAt: now,
            ),
          );

      await db.into(db.users).insert(
            UsersCompanion.insert(
              employeeId: employeeId,
              login: _loginController.text.trim(),
              passwordHash: _hashPassword(_passwordController.text),
              role: 'ADMIN',
              createdAt: now,
              updatedAt: now,
            ),
          );

      await db.into(db.settings).insert(
            SettingsCompanion.insert(
              key: 'shop_name',
              value: _shopNameController.text.trim(),
            ),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'shop_address',
              value: _shopAddressController.text.trim(),
            ),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(
              key: 'shop_phone',
              value: _shopPhoneController.text.trim(),
            ),
          );
      if (_shopEmailController.text.trim().isNotEmpty) {
        await db.into(db.settings).insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'shop_email',
                value: _shopEmailController.text.trim(),
              ),
            );
      }
      if (_shopNiuController.text.trim().isNotEmpty) {
        await db.into(db.settings).insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'shop_niu',
                value: _shopNiuController.text.trim(),
              ),
            );
      }
      if (_logoPath != null && _logoPath!.isNotEmpty) {
        final appDir = await getApplicationDocumentsDirectory();
        final logoDir = Directory('${appDir.path}/electradesk_logo');
        if (!await logoDir.exists()) await logoDir.create(recursive: true);
        final ext = p.extension(_logoPath!) == '' ? '.png' : p.extension(_logoPath!);
        final destPath = '${logoDir.path}/logo$ext';
        await File(_logoPath!).copy(destPath);
        await db.into(db.settings).insertOnConflictUpdate(
              SettingsCompanion.insert(
                key: 'shop_logo_path',
                value: destPath,
              ),
            );
      }

      if (mounted) {
        context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.settings,
                    size: 64,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Configuration initiale',
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Configurez votre boutique et créez le compte administrateur',
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  AppTextField(
                    controller: _shopNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la boutique *',
                      prefixIcon: Icon(Icons.store),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obligatoire' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _shopAddressController,
                    decoration: const InputDecoration(
                      labelText: 'Adresse de la boutique',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _shopPhoneController,
                    decoration: const InputDecoration(
                      labelText: 'Téléphone de la boutique',
                      prefixIcon: Icon(Icons.phone),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ExpansionTile(
                    title: const Text('Options avancées'),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            AppTextField(
                              controller: _shopEmailController,
                              decoration: const InputDecoration(
                                labelText: 'Email de la boutique',
                                prefixIcon: Icon(Icons.email),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _shopNiuController,
                              decoration: const InputDecoration(
                                labelText: 'NIU / NIF (numéro fiscal)',
                                prefixIcon: Icon(Icons.badge),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final r = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                          );
                          if (r != null && r.files.single.path != null) {
                            setState(() => _logoPath = r.files.single.path);
                          }
                        },
                        icon: const Icon(Icons.image),
                        label: Text(_logoPath != null ? 'Logo sélectionné' : 'Logo (facturation)'),
                      ),
                      if (_logoPath != null)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _logoPath = null),
                          tooltip: 'Supprimer',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _adminNameController,
                    decoration: const InputDecoration(
                      labelText: 'Nom de l\'administrateur',
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obligatoire' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _loginController,
                    decoration: const InputDecoration(
                      labelText: 'Identifiant de connexion',
                      prefixIcon: Icon(Icons.badge),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obligatoire' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: 'Mot de passe',
                      prefixIcon: const Icon(Icons.lock),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(
                              () => _obscurePassword = !_obscurePassword);
                        },
                      ),
                    ),
                    obscureText: _obscurePassword,
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Obligatoire';
                      if (v.length < 6) return 'Minimum 6 caractères';
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _isLoading ? null : _handleSetup,
                    child: _isLoading
                        ? const SizedBox(
                            height: 24,
                            width: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Configurer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

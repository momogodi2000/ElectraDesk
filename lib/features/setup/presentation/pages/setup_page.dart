import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/l10n/app_localizations.dart';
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
  final _shopRccmController = TextEditingController();
  final _shopVatController = TextEditingController();
  String _countryCode = 'CM'; // Cameroon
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
    _shopRccmController.dispose();
    _shopVatController.dispose();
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

      // Business legal profile (singleton row id=1) used by receipts.
      await db.into(db.businessProfiles).insert(
            BusinessProfilesCompanion(
              id: const Value(1),
              shopName: Value(_shopNameController.text.trim()),
              ownerName: Value(_adminNameController.text.trim()),
              phone: Value(_shopPhoneController.text.trim()),
              email: _shopEmailController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopEmailController.text.trim()),
              address: Value(_shopAddressController.text.trim()),
              country: Value(_countryCode),
              taxNumber: _shopNiuController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopNiuController.text.trim()),
              businessRegistrationNumber:
                  _shopRccmController.text.trim().isEmpty
                      ? const Value.absent()
                      : Value(_shopRccmController.text.trim()),
              vatNumber: _shopVatController.text.trim().isEmpty
                  ? const Value.absent()
                  : Value(_shopVatController.text.trim()),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
      if (_logoPath != null && _logoPath!.isNotEmpty) {
        final logoDirPath = await AppDataPathService.getLogoDirectoryPath();
        final ext = p.extension(_logoPath!) == '' ? '.png' : p.extension(_logoPath!);
        final destPath = '$logoDirPath/logo$ext';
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
            content: Text('${AppLocalizations.of(context)!.error}: $e'),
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
    final l10n = AppLocalizations.of(context)!;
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
                    l10n.initialSetup,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.setupDescription,
                    style: Theme.of(context).textTheme.bodyMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  AppTextField(
                    controller: _shopNameController,
                    decoration: InputDecoration(
                      labelText: l10n.shopName,
                      prefixIcon: const Icon(Icons.store),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _shopAddressController,
                    decoration: InputDecoration(
                      labelText: l10n.shopAddress,
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _shopPhoneController,
                    decoration: InputDecoration(
                      labelText: l10n.shopPhone,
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
                            DropdownButtonFormField<String>(
                              // ignore: deprecated_member_use
                              value: _countryCode,
                              decoration: InputDecoration(
                                labelText: 'Pays',
                                prefixIcon: const Icon(Icons.language),
                              ),
                              items: const [
                                DropdownMenuItem(value: 'CM', child: Text('Cameroun')),
                                DropdownMenuItem(value: 'SN', child: Text('Sénégal')),
                                DropdownMenuItem(
                                  value: 'CI',
                                  child: Text("Côte d'Ivoire"),
                                ),
                              ],
                              onChanged: (v) => setState(() => _countryCode = v ?? 'CM'),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _shopEmailController,
                              decoration: InputDecoration(
                                labelText: l10n.shopEmail,
                                prefixIcon: Icon(Icons.email),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _shopNiuController,
                              decoration: InputDecoration(
                                labelText: l10n.niuNif,
                                prefixIcon: Icon(Icons.badge),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _shopRccmController,
                              decoration: const InputDecoration(
                                labelText: 'RCCM (enregistrement)',
                                prefixIcon: Icon(Icons.badge_outlined),
                              ),
                            ),
                            const SizedBox(height: 12),
                            AppTextField(
                              controller: _shopVatController,
                              decoration: const InputDecoration(
                                labelText: 'TVA (optionnel)',
                                prefixIcon: Icon(Icons.receipt_long),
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
                        label: Text(_logoPath != null ? l10n.logoSelected : l10n.logoReceipt),
                      ),
                      if (_logoPath != null)
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => setState(() => _logoPath = null),
                          tooltip: l10n.delete,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _adminNameController,
                    decoration: InputDecoration(
                      labelText: l10n.adminName,
                      prefixIcon: Icon(Icons.person),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _loginController,
                    decoration: InputDecoration(
                      labelText: l10n.loginId,
                      prefixIcon: Icon(Icons.badge),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.requiredField : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: _passwordController,
                    decoration: InputDecoration(
                      labelText: l10n.password,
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
                      if (v == null || v.isEmpty) return l10n.requiredField;
                      if (v.length < 6) return l10n.minChars;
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
                        : Text(l10n.configure),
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

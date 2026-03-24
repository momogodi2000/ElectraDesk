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

/// Initial setup page - creates first admin user when no users exist.
/// Multi-step wizard with animations.
class SetupPage extends ConsumerStatefulWidget {
  const SetupPage({super.key});

  @override
  ConsumerState<SetupPage> createState() => _SetupPageState();
}

class _SetupPageState extends ConsumerState<SetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _step1FormKey = GlobalKey<FormState>();
  final _step3FormKey = GlobalKey<FormState>();
  final _shopNameController = TextEditingController();
  final _shopAddressController = TextEditingController();
  final _shopPhoneController = TextEditingController();
  final _shopEmailController = TextEditingController();
  final _shopNiuController = TextEditingController();
  final _shopRccmController = TextEditingController();
  final _shopVatController = TextEditingController();
  String _countryCode = 'CM';
  final _adminNameController = TextEditingController();
  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _logoPath;
  int _currentStep = 0;

  static const _totalSteps = 3;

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

  bool _validateStep1() {
    return _step1FormKey.currentState?.validate() ?? false;
  }

  bool _validateStep3() {
    return _step3FormKey.currentState?.validate() ?? false;
  }

  void _goNext() {
    if (_currentStep == 0 && !_validateStep1()) return;
    if (_currentStep == 2) {
      _handleSetup();
      return;
    }
    setState(() => _currentStep++);
  }

  void _goPrevious() {
    if (_currentStep == 0) return;
    setState(() => _currentStep--);
  }

  Future<void> _handleSetup() async {
    if (_currentStep != 2 || !_validateStep3()) return;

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
        final ext = p.extension(_logoPath!) == ''
            ? '.png'
            : p.extension(_logoPath!);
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.primary.withValues(alpha: 0.08),
              colorScheme.primaryContainer.withValues(alpha: 0.06),
              colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(theme, l10n),
              _buildStepper(colorScheme),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Form(
                        key: _formKey,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0.03, 0),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: _buildStepContent(l10n, theme, colorScheme),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _buildNavigationButtons(l10n, colorScheme),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.settings_rounded,
              size: 48,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.initialSetup,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            l10n.setupDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildStepper(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
      child: Row(
        children: List.generate(_totalSteps * 2 - 1, (index) {
          if (index.isOdd) {
            final stepIndex = index ~/ 2;
            final isCompleted = stepIndex < _currentStep;
            return Expanded(
              child: Container(
                height: 3,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? colorScheme.primary
                      : colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            );
          }
          final stepIndex = index ~/ 2;
          final isActive = stepIndex == _currentStep;
          final isCompleted = stepIndex < _currentStep;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            width: 36,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            child: Container(
                width: 36,
                height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? colorScheme.primary
                    : isActive
                        ? colorScheme.primary
                        : colorScheme.surfaceContainerHighest,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: colorScheme.primary.withValues(alpha: 0.4),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: isCompleted
                  ? Icon(
                      Icons.check,
                      size: 20,
                      color: colorScheme.onPrimary,
                    )
                  : Center(
                      child: Text(
                        '${stepIndex + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: isActive
                              ? colorScheme.onPrimary
                              : colorScheme.onSurfaceVariant,
                          fontSize: 14,
                        ),
                      ),
                    ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStepContent(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    switch (_currentStep) {
      case 0:
        return _buildStep1(l10n, theme, colorScheme);
      case 1:
        return _buildStep2(l10n, theme, colorScheme);
      case 2:
        return _buildStep3(l10n, theme, colorScheme);
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildStep1(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Form(
      key: _step1FormKey,
      child: Column(
        key: const ValueKey<int>(0),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepTitle(theme, 'Informations de la boutique'),
          const SizedBox(height: 24),
          AppTextField(
            controller: _shopNameController,
            decoration: InputDecoration(
              labelText: l10n.shopName,
              prefixIcon: const Icon(Icons.store_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? l10n.requiredField : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopAddressController,
            decoration: InputDecoration(
              labelText: l10n.shopAddress,
              prefixIcon: const Icon(Icons.location_on_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            maxLines: 2,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopPhoneController,
            decoration: InputDecoration(
              labelText: l10n.shopPhone,
              prefixIcon: const Icon(Icons.phone_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Form(
      child: Column(
        key: const ValueKey<int>(1),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepTitle(theme, 'Options avancées'),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            // ignore: deprecated_member_use
            value: _countryCode,
            decoration: InputDecoration(
              labelText: 'Pays',
              prefixIcon: const Icon(Icons.language_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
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
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopEmailController,
            decoration: InputDecoration(
              labelText: l10n.shopEmail,
              prefixIcon: const Icon(Icons.email_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopNiuController,
            decoration: InputDecoration(
              labelText: l10n.niuNif,
              prefixIcon: const Icon(Icons.badge_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopRccmController,
            decoration: InputDecoration(
              labelText: 'RCCM (enregistrement)',
              prefixIcon: const Icon(Icons.badge_outlined),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _shopVatController,
            decoration: InputDecoration(
              labelText: 'TVA (optionnel)',
              prefixIcon: const Icon(Icons.receipt_long_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final r = await FilePicker.platform.pickFiles(
                      type: FileType.image,
                      allowMultiple: false,
                    );
                    if (r != null && r.files.single.path != null) {
                      setState(() => _logoPath = r.files.single.path);
                    }
                  },
                  icon: const Icon(Icons.image_rounded),
                  label: Text(
                    _logoPath != null ? l10n.logoSelected : l10n.logoReceipt,
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              if (_logoPath != null) ...[
                const SizedBox(width: 12),
                IconButton.filled(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _logoPath = null),
                  tooltip: l10n.delete,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep3(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Form(
      key: _step3FormKey,
      child: Column(
        key: const ValueKey<int>(2),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildStepTitle(theme, 'Compte administrateur'),
          const SizedBox(height: 24),
          AppTextField(
            controller: _adminNameController,
            decoration: InputDecoration(
              labelText: l10n.adminName,
              prefixIcon: const Icon(Icons.person_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? l10n.requiredField : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _loginController,
            decoration: InputDecoration(
              labelText: l10n.loginId,
              prefixIcon: const Icon(Icons.badge_rounded),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            validator: (v) =>
                (v == null || v.isEmpty) ? l10n.requiredField : null,
          ),
          const SizedBox(height: 16),
          AppTextField(
            controller: _passwordController,
            decoration: InputDecoration(
              labelText: l10n.password,
              prefixIcon: const Icon(Icons.lock_rounded),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
              filled: true,
              fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            obscureText: _obscurePassword,
            validator: (v) {
              if (v == null || v.isEmpty) return l10n.requiredField;
              if (v.length < 6) return l10n.minChars;
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStepTitle(ThemeData theme, String title) {
    return Text(
      title,
      style: theme.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _buildNavigationButtons(
    AppLocalizations l10n,
    ColorScheme colorScheme,
  ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: colorScheme.surface.withValues(alpha: 0.95),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _isLoading ? null : _goPrevious,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.arrow_back),
                      SizedBox(width: 8),
                      Text('Précédent'),
                    ],
                  ),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 16),
            Expanded(
              flex: _currentStep > 0 ? 1 : 2,
              child: FilledButton(
                onPressed: _isLoading ? null : _goNext,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            _currentStep == 2 ? l10n.configure : 'Suivant',
                          ),
                          if (_currentStep < 2) ...[
                            const SizedBox(width: 8),
                            const Icon(Icons.arrow_forward),
                          ],
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

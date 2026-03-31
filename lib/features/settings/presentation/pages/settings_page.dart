import 'dart:io';

import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/keyboard/keyboard_mode_provider.dart';
import 'package:electradesk/core/locale/locale_provider.dart';
import 'package:electradesk/core/observability/sentry_service.dart';
import 'package:electradesk/core/observability/posthog_service.dart';
import 'package:electradesk/core/security/session_service.dart';
import 'package:electradesk/core/theme/theme_provider.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  String _shopName = '';
  String _shopAddress = '';
  String _shopPhone = '';
  String _shopEmail = '';
  String _shopNiu = '';
  String? _shopLogoPath;
  bool _sentryEnabled = true;
  bool _posthogEnabled = true;
  int _sessionTimeoutMinutes = 15;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();

    for (final s in settings) {
      switch (s.key) {
        case 'shop_name':
          _shopName = s.value;
          break;
        case 'shop_address':
          _shopAddress = s.value;
          break;
        case 'shop_phone':
          _shopPhone = s.value;
          break;
        case 'shop_email':
          _shopEmail = s.value;
          break;
        case 'shop_niu':
          _shopNiu = s.value;
          break;
        case 'shop_logo_path':
          _shopLogoPath = s.value.isEmpty ? null : s.value;
          break;
        case 'sentry_enabled':
          _sentryEnabled = !(s.value.trim() == '0' || s.value.trim().toLowerCase() == 'false');
          break;
        case 'posthog_enabled':
          _posthogEnabled = !(s.value.trim() == '0' || s.value.trim().toLowerCase() == 'false');
          break;
      }
    }

    _sessionTimeoutMinutes = await SessionService.timeoutMinutes();

    if (mounted) setState(() {});
  }

  String _themeModeLabel(ThemeMode mode, AppLocalizations l10n) {
    switch (mode) {
      case ThemeMode.light:
        return l10n.light;
      case ThemeMode.dark:
        return l10n.dark;
      case ThemeMode.system:
        return l10n.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final currentLocale = ref.watch(localeProvider);

    return AppScaffold(
      title: l10n.settings,
      child: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          PageSectionCard(
            child: Row(
              children: [
                Expanded(
                  child: PageHeader(
                    title: l10n.settings,
                    subtitle: l10n.setupDescription,
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _showShopConfigDialog,
                  icon: const Icon(Icons.store_rounded),
                  label: Text(l10n.shopInfo),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          PageSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  title: l10n.language,
                  subtitle: l10n.setupDescription,
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.language),
                  title: Text(l10n.language),
                  subtitle: Text(
                    currentLocale?.languageCode == 'en'
                        ? l10n.languageEnglish
                        : l10n.languageFrench,
                  ),
                  trailing: DropdownButton<Locale?>(
                    value: currentLocale,
                    items: [
                      DropdownMenuItem(value: null, child: Text(l10n.system)),
                      const DropdownMenuItem(
                        value: Locale('fr'),
                        child: Text('Francais'), // l10n-exempt
                      ),
                      const DropdownMenuItem(
                        value: Locale('en'),
                        child: Text('English'), // l10n-exempt
                      ),
                    ],
                    onChanged: (value) {
                      ref.read(localeProvider.notifier).setLocale(value);
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.keyboard),
                  title: Text(l10n.keyboard),
                  subtitle: Text(
                    ref.watch(keyboardModeProvider)
                        ? l10n.appVirtualKeyboard
                        : l10n.deviceKeyboard,
                  ),
                  trailing: DropdownButton<bool>(
                    value: ref.watch(keyboardModeProvider),
                    items: [
                      DropdownMenuItem(
                        value: true,
                        child: Text(l10n.appVirtualKeyboard),
                      ),
                      DropdownMenuItem(
                        value: false,
                        child: Text(l10n.deviceKeyboard),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        ref
                            .read(keyboardModeProvider.notifier)
                            .setUseAppKeyboard(value);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.palette_outlined),
                  title: Text(l10n.theme),
                  subtitle: Text(
                    _themeModeLabel(ref.watch(themeModeProvider), l10n),
                  ),
                  trailing: DropdownButton<ThemeMode>(
                    value: ref.watch(themeModeProvider),
                    items: [
                      DropdownMenuItem(
                        value: ThemeMode.light,
                        child: Text(l10n.light),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.dark,
                        child: Text(l10n.dark),
                      ),
                      DropdownMenuItem(
                        value: ThemeMode.system,
                        child: Text(l10n.system),
                      ),
                    ],
                    onChanged: (mode) {
                      if (mode != null) {
                        ref.read(themeModeProvider.notifier).setThemeMode(mode);
                      }
                    },
                  ),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.bug_report_outlined),
                  title: const Text('Sentry'), // l10n-exempt (brand)
                  subtitle: Text(_sentryEnabled ? l10n.active : l10n.inactive),
                  value: _sentryEnabled,
                  onChanged: (v) async {
                    setState(() => _sentryEnabled = v);
                    await SentryService.setEnabled(v);
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.insights_outlined),
                  title: const Text('PostHog'), // l10n-exempt (brand)
                  subtitle: Text(_posthogEnabled ? l10n.active : l10n.inactive),
                  value: _posthogEnabled,
                  onChanged: (v) async {
                    setState(() => _posthogEnabled = v);
                    await PosthogService.setEnabled(v);
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('Session timeout'), // l10n-exempt
                  subtitle: Text('$_sessionTimeoutMinutes min'),
                  trailing: SizedBox(
                    width: 120,
                    child: DropdownButton<int>(
                      value: _sessionTimeoutMinutes,
                      isExpanded: true,
                      items: const [5, 10, 15, 30, 60]
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text('$m min'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) async {
                        if (v == null) return;
                        setState(() => _sessionTimeoutMinutes = v);
                        await SessionService.setTimeoutMinutes(v);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          PageSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeader(
                  title: l10n.shopInfo,
                  subtitle: _shopName.isEmpty ? l10n.shopName : _shopName,
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.store),
                  title: Text(l10n.shopInfo),
                  subtitle: Text(_shopName.isEmpty ? l10n.shopName : _shopName),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showShopConfigDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email),
                  title: Text(l10n.dailyReport),
                  subtitle: Text(l10n.dailyReportSubtitle),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => context.push('/settings/report-config'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showShopConfigDialog() async {
    final l10n = AppLocalizations.of(context)!;

    final nameCtrl = TextEditingController(text: _shopName);
    final addressCtrl = TextEditingController(text: _shopAddress);
    final phoneCtrl = TextEditingController(text: _shopPhone);
    final emailCtrl = TextEditingController(text: _shopEmail);
    final niuCtrl = TextEditingController(text: _shopNiu);

    String? pickedPath;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) => AlertDialog(
          title: Text(l10n.shopInfo),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 430,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppTextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.shopName,
                      prefixIcon: const Icon(Icons.store),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: addressCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.address,
                      prefixIcon: const Icon(Icons.location_on),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: phoneCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.phone,
                      prefixIcon: const Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: emailCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.email,
                      prefixIcon: const Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  AppTextField(
                    controller: niuCtrl,
                    decoration: InputDecoration(
                      labelText: l10n.niuNif,
                      prefixIcon: const Icon(Icons.badge),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(l10n.logoReceiptShort),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () async {
                          final r = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                          );
                          if (r != null && r.files.single.path != null) {
                            setStateDialog(
                              () => pickedPath = r.files.single.path,
                            );
                          }
                        },
                        icon: const Icon(Icons.image, size: 18),
                        label: Text(l10n.choose),
                      ),
                      const SizedBox(width: 8),
                      if (pickedPath != null || _shopLogoPath != null)
                        Text(
                          pickedPath != null ? l10n.newLogo : l10n.currentLogo,
                          style: const TextStyle(color: Colors.green),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.save),
            ),
          ],
        ),
      ),
    );

    if (result != true || !mounted) return;

    final db = getIt<AppDatabase>();

    Future<void> saveSetting(String key, String value) async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: value),
          );
    }

    await saveSetting('shop_name', nameCtrl.text.trim());
    await saveSetting('shop_address', addressCtrl.text.trim());
    await saveSetting('shop_phone', phoneCtrl.text.trim());
    await saveSetting('shop_email', emailCtrl.text.trim());
    await saveSetting('shop_niu', niuCtrl.text.trim());

    if (pickedPath != null) {
      final logoDirPath = await AppDataPathService.getLogoDirectoryPath();
      final ext = p.extension(pickedPath!).isEmpty
          ? '.png'
          : p.extension(pickedPath!);
      final destPath = '$logoDirPath/logo$ext';
      await File(pickedPath!).copy(destPath);
      await saveSetting('shop_logo_path', destPath);
      _shopLogoPath = destPath;
    }

    setState(() {
      _shopName = nameCtrl.text.trim();
      _shopAddress = addressCtrl.text.trim();
      _shopPhone = phoneCtrl.text.trim();
      _shopEmail = emailCtrl.text.trim();
      _shopNiu = niuCtrl.text.trim();
    });
  }
}

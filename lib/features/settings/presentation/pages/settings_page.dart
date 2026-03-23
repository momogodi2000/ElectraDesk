import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/keyboard/keyboard_mode_provider.dart';
import 'package:electradesk/core/locale/locale_provider.dart';
import 'package:electradesk/core/theme/theme_provider.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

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
      }
    }
    setState(() {});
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
    return AppScaffold(
      title: l10n.settings,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ListTile(
            leading: const Icon(Icons.language),
            title: Text(l10n.language),
            subtitle: Text(
              ref.watch(localeProvider)?.languageCode == 'en' ? 'English' : 'Français',
            ),
            trailing: DropdownButton<Locale?>(
              value: ref.watch(localeProvider),
              items: [
                DropdownMenuItem(value: null, child: Text(l10n.system)),
                DropdownMenuItem(value: const Locale('fr'), child: Text('Français')),
                DropdownMenuItem(value: const Locale('en'), child: Text('English')),
              ],
              onChanged: (v) {
                ref.read(localeProvider.notifier).setLocale(v);
              },
            ),
          ),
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
              onChanged: (v) {
                if (v != null) {
                  ref.read(keyboardModeProvider.notifier).setUseAppKeyboard(v);
                }
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.theme),
            subtitle: Text(_themeModeLabel(ref.watch(themeModeProvider), l10n)),
            trailing: DropdownButton<ThemeMode>(
              value: ref.watch(themeModeProvider),
              items: [
                DropdownMenuItem(value: ThemeMode.light, child: Text(l10n.light)),
                DropdownMenuItem(value: ThemeMode.dark, child: Text(l10n.dark)),
                DropdownMenuItem(value: ThemeMode.system, child: Text(l10n.system)),
              ],
              onChanged: (mode) {
                if (mode != null) {
                  ref.read(themeModeProvider.notifier).setThemeMode(mode);
                }
              },
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.store),
            title: Text(l10n.shopInfo),
            subtitle: Text(_shopName.isEmpty ? '...' : _shopName),
            onTap: () => _showShopConfigDialog(),
          ),
          ListTile(
            leading: const Icon(Icons.email),
            title: Text(l10n.dailyReport),
            subtitle: Text(l10n.dailyReportSubtitle),
            onTap: () => context.push('/settings/report-config'),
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
    String? newLogoPath = _shopLogoPath;
    String? pickedPath;

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(l10n.shopInfo),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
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
                  Text(l10n.logoReceiptShort, style: const TextStyle(fontSize: 12)),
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
                            setState(() => pickedPath = r.files.single.path);
                          }
                        },
                        icon: const Icon(Icons.image, size: 18),
                        label: Text(l10n.choose),
                      ),
                      if (pickedPath != null || newLogoPath != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            pickedPath != null ? l10n.newLogo : l10n.currentLogo,
                            style: const TextStyle(fontSize: 12, color: Colors.green),
                          ),
                        ),
                      if (pickedPath != null)
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () => setState(() => pickedPath = null),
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
    if (result == true && mounted) {
      final db = getIt<AppDatabase>();
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_name', value: nameCtrl.text.trim()),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_address', value: addressCtrl.text.trim()),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_phone', value: phoneCtrl.text.trim()),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_email', value: emailCtrl.text.trim()),
          );
      await db.into(db.settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_niu', value: niuCtrl.text.trim()),
          );
      if (pickedPath != null) {
        final logoDirPath = await AppDataPathService.getLogoDirectoryPath();
        final ext = p.extension(pickedPath!) == '' ? '.png' : p.extension(pickedPath!);
        final destPath = '$logoDirPath/logo$ext';
        await File(pickedPath!).copy(destPath);
        await db.into(db.settings).insertOnConflictUpdate(
              SettingsCompanion.insert(key: 'shop_logo_path', value: destPath),
            );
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
}

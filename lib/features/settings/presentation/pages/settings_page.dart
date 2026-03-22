import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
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

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Paramètres',
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          ListTile(
            leading: const Icon(Icons.store),
            title: const Text('Informations boutique'),
            subtitle: Text(_shopName.isEmpty ? 'Nom, adresse, logo...' : _shopName),
            onTap: () => _showShopConfigDialog(),
          ),
          ListTile(
            leading: const Icon(Icons.email),
            title: const Text('Rapport quotidien'),
            subtitle: const Text('Email (optionnel), Google Drive'),
            onTap: () => context.push('/settings/report-config'),
          ),
        ],
      ),
    );
  }

  Future<void> _showShopConfigDialog() async {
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
          title: const Text('Informations boutique'),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nom de la boutique *',
                      prefixIcon: Icon(Icons.store),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: addressCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Adresse',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: phoneCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Téléphone',
                      prefixIcon: Icon(Icons.phone),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.email),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: niuCtrl,
                    decoration: const InputDecoration(
                      labelText: 'NIU / NIF',
                      prefixIcon: Icon(Icons.badge),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Logo (ticket de caisse)', style: TextStyle(fontSize: 12)),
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
                        label: const Text('Choisir'),
                      ),
                      if (pickedPath != null || newLogoPath != null)
                        Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            pickedPath != null ? 'Nouveau logo' : 'Logo actuel',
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
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Enregistrer'),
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
        final appDir = await getApplicationDocumentsDirectory();
        final logoDir = Directory('${appDir.path}/electradesk_logo');
        if (!await logoDir.exists()) await logoDir.create(recursive: true);
        final ext = p.extension(pickedPath!) == '' ? '.png' : p.extension(pickedPath!);
        final destPath = '${logoDir.path}/logo$ext';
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

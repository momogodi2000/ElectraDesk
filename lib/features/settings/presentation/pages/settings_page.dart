import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    final name = settings.cast<Setting?>().firstWhere(
        (s) => s?.key == 'shop_name',
        orElse: () => null);
    setState(() => _shopName = name?.value ?? '');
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
            title: const Text('Nom de la boutique'),
            subtitle: Text(_shopName.isEmpty ? 'Non configuré' : _shopName),
            onTap: () => _showShopNameDialog(),
          ),
          ListTile(
            leading: const Icon(Icons.email),
            title: const Text('Rapport quotidien'),
            subtitle: const Text('Email, Google Drive'),
            onTap: () => context.push('/settings/report-config'),
          ),
        ],
      ),
    );
  }

  Future<void> _showShopNameDialog() async {
    final controller = TextEditingController(text: _shopName);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nom de la boutique'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Nom affiché',
            hintText: 'Ex: Électro Shop Douala',
          ),
          autofocus: true,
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
    );
    if (result == true && mounted) {
      final name = controller.text.trim();
      await getIt<AppDatabase>().into(getIt<AppDatabase>().settings).insertOnConflictUpdate(
            SettingsCompanion.insert(key: 'shop_name', value: name),
          );
      setState(() => _shopName = name);
    }
  }
}

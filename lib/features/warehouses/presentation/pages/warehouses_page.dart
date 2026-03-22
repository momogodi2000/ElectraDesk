import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/warehouses/data/warehouse_repository.dart';
import 'package:electradesk/features/warehouses/presentation/widgets/warehouse_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class WarehousesPage extends ConsumerStatefulWidget {
  const WarehousesPage({super.key});

  @override
  ConsumerState<WarehousesPage> createState() => _WarehousesPageState();
}

class _WarehousesPageState extends ConsumerState<WarehousesPage> {
  final _repo = WarehouseRepository();
  List<Warehouse> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _list = await _repo.getAllWarehouses();
    setState(() => _loading = false);
  }

  Future<void> _showForm([Warehouse? w]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => WarehouseFormDialog(warehouse: w),
    );
    if (result == null || !mounted) return;
    if (result is WarehousesCompanion) {
      await _repo.insertWarehouse(result);
    } else if (result is Warehouse) {
      await _repo.updateWarehouse(result);
    }
    _load();
  }

  Future<void> _delete(Warehouse w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'entrepôt'),
        content: Text('Supprimer "${w.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _repo.deleteWarehouse(w.id);
      _load();
    }
  }

  Future<void> _setDefault(Warehouse w) async {
    for (final x in _list) {
      await _repo.updateWarehouse(
        x.copyWith(isDefault: x.id == w.id ? 1 : 0),
      );
    }
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Entrepôts / Boutiques',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? const Center(child: Text('Aucun entrepôt'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final w = _list[i];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Icon(
                            w.isDefault == 1 ? Icons.store : Icons.warehouse,
                          ),
                        ),
                        title: Row(
                          children: [
                            Text(w.name),
                            if (w.isDefault == 1)
                              Padding(
                                padding: const EdgeInsets.only(left: 8),
                                child: Chip(
                                  label: const Text('Par défaut'),
                                  padding: EdgeInsets.zero,
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                          ],
                        ),
                        subtitle: w.address != null && w.address!.isNotEmpty
                            ? Text(w.address!)
                            : null,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (w.isDefault != 1)
                              TextButton(
                                onPressed: () => _setDefault(w),
                                child: const Text('Définir par défaut'),
                              ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showForm(w),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _delete(w),
                            ),
                          ],
                        ),
                        onTap: () => _showForm(w),
                      ),
                    );
                  },
                ),
    );
  }
}

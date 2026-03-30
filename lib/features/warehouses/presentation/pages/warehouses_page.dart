import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/warehouses/data/warehouse_repository.dart';
import 'package:electradesk/features/warehouses/presentation/widgets/warehouse_form_dialog.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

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
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showForm([Warehouse? warehouse]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => WarehouseFormDialog(warehouse: warehouse),
    );
    if (result == null || !mounted) return;
    if (result is WarehousesCompanion) {
      await _repo.insertWarehouse(result);
    } else if (result is Warehouse) {
      await _repo.updateWarehouse(result);
    }
    await _load();
  }

  Future<void> _delete(Warehouse warehouse) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.delete),
        content: Text('Delete "${warehouse.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _repo.deleteWarehouse(warehouse.id);
      await _load();
    }
  }

  Future<void> _setDefault(Warehouse warehouse) async {
    for (final item in _list) {
      await _repo.updateWarehouse(
        item.copyWith(isDefault: item.id == warehouse.id ? 1 : 0),
      );
    }
    if (mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Warehouses',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? EmptyStatePanel(
                  icon: Icons.warehouse_outlined,
                  title: 'No warehouse configured',
                  action: FilledButton.icon(
                    onPressed: () => _showForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add warehouse'),
                  ),
                )
              : Column(
                  children: [
                    PageSectionCard(
                      child: PageHeader(
                        title: 'Warehouses and stores',
                        subtitle:
                            '${_list.length} configured location(s), ${_list.where((w) => w.isDefault == 1).length} default',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _list.length,
                        itemBuilder: (_, i) {
                          final warehouse = _list[i];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: PageSectionCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  child: Icon(
                                    warehouse.isDefault == 1
                                        ? Icons.store
                                        : Icons.warehouse,
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Text(warehouse.name),
                                    if (warehouse.isDefault == 1)
                                      const Padding(
                                        padding: EdgeInsets.only(left: 8),
                                        child: Chip(
                                          label: Text('Default'),
                                          padding: EdgeInsets.zero,
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: warehouse.address != null &&
                                        warehouse.address!.isNotEmpty
                                    ? Text(warehouse.address!)
                                    : null,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (warehouse.isDefault != 1)
                                      TextButton(
                                        onPressed: () => _setDefault(warehouse),
                                        child: const Text('Set default'),
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => _showForm(warehouse),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _delete(warehouse),
                                    ),
                                  ],
                                ),
                                onTap: () => _showForm(warehouse),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }
}

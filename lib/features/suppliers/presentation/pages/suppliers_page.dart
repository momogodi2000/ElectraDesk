import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/suppliers/data/supplier_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/suppliers/presentation/widgets/supplier_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class SuppliersPage extends ConsumerStatefulWidget {
  const SuppliersPage({super.key});

  @override
  ConsumerState<SuppliersPage> createState() => _SuppliersPageState();
}

class _SuppliersPageState extends ConsumerState<SuppliersPage> {
  final _repo = SupplierRepository();
  final _searchController = TextEditingController();
  List<Supplier> _suppliers = [];
  List<Supplier> _filtered = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await _repo.getAllSuppliers();
    setState(() {
      _suppliers = list;
      _filtered = _filter(list);
      _loading = false;
    });
  }

  List<Supplier> _filter(List<Supplier> list) {
    final q = _searchController.text.toLowerCase().trim();
    if (q.isEmpty) return list;
    return list.where((s) {
      return s.name.toLowerCase().contains(q) ||
          (s.phone?.toLowerCase().contains(q) ?? false) ||
          (s.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _showForm([Supplier? supplier]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => SupplierFormDialog(supplier: supplier),
    );
    if (result == null || !mounted) return;
    if (result is SuppliersCompanion) {
      await _repo.insertSupplier(result);
    } else if (result is Supplier) {
      await _repo.updateSupplier(result);
    }
    _load();
  }

  Future<void> _confirmDelete(Supplier s) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteSupplier),
        content: Text(l10n.deleteSupplierConfirm(s.name)),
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
      await _repo.deleteSupplier(s.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.suppliers,
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
          tooltip: l10n.newSupplier,
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) =>
                  setState(() => _filtered = _filter(_suppliers)),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          l10n.noSupplier,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final s = _filtered[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.business),
                              ),
                              title: Text(s.name),
                              subtitle: Text(
                                [s.phone, s.email]
                                    .whereType<String>()
                                    .where((e) => e.isNotEmpty)
                                    .join(' • '),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _showForm(s);
                                  if (v == 'delete') _confirmDelete(s);
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.edit),
                                        const SizedBox(width: 8),
                                        Text(l10n.modify),
                                      ],
                                    ),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        const Icon(Icons.delete, color: Colors.red),
                                        const SizedBox(width: 8),
                                        Text(l10n.delete,
                                            style:
                                                const TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              onTap: () => _showForm(s),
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

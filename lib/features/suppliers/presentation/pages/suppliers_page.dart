import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/suppliers/data/supplier_repository.dart';
import 'package:electradesk/features/suppliers/presentation/widgets/supplier_form_dialog.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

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
    if (!mounted) return;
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
    await _load();
  }

  Future<void> _confirmDelete(Supplier s) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteSupplier),
        content: Text(l10n.deleteSupplierConfirm(s.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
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
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.suppliers,
      actions: [
        IconButton(icon: const Icon(Icons.add), onPressed: () => _showForm(), tooltip: l10n.newSupplier),
      ],
      child: Column(
        children: [
          PageSectionCard(
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: l10n.search,
                prefixIcon: const Icon(Icons.search_rounded),
              ),
              onChanged: (_) => setState(() => _filtered = _filter(_suppliers)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? EmptyStatePanel(icon: Icons.business_outlined, title: l10n.noSupplier)
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final s = _filtered[i];
                          return PageSectionCard(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.business)),
                              title: Text(s.name),
                              subtitle: Text(
                                [s.phone, s.email]
                                    .whereType<String>()
                                    .where((e) => e.isNotEmpty)
                                    .join(' | '),
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _showForm(s);
                                  if (v == 'delete') _confirmDelete(s);
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(value: 'edit', child: Text(l10n.modify)),
                                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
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

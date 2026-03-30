import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';
import 'package:electradesk/features/clients/presentation/widgets/client_form_dialog.dart';
import 'package:electradesk/features/loyalty/data/loyalty_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

class ClientsPage extends ConsumerStatefulWidget {
  const ClientsPage({super.key});

  @override
  ConsumerState<ClientsPage> createState() => _ClientsPageState();
}

class _ClientsPageState extends ConsumerState<ClientsPage> {
  final _repo = ClientRepository();
  final _loyaltyService = LoyaltyService();
  final _searchController = TextEditingController();
  List<Client> _clients = [];
  List<Client> _filtered = [];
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
    final list = await _repo.getAllClients();
    if (!mounted) return;
    setState(() {
      _clients = list;
      _filtered = _filter(list);
      _loading = false;
    });
  }

  String _contactText(Client c) {
    final parts = <String>[];
    if (c.phone != null && c.phone!.isNotEmpty) parts.add(c.phone!);
    if (c.email != null && c.email!.isNotEmpty) parts.add(c.email!);
    return parts.join(' | ');
  }

  List<Client> _filter(List<Client> list) {
    final q = _searchController.text.toLowerCase().trim();
    if (q.isEmpty) return list;
    return list.where((c) {
      return c.name.toLowerCase().contains(q) ||
          (c.phone?.toLowerCase().contains(q) ?? false) ||
          (c.email?.toLowerCase().contains(q) ?? false);
    }).toList();
  }

  Future<void> _showForm([Client? client]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ClientFormDialog(client: client),
    );
    if (result == null || !mounted) return;
    if (result is ClientsCompanion) {
      await _repo.insertClient(result);
    } else if (result is Client) {
      await _repo.updateClient(result);
    }
    await _load();
  }

  Future<void> _showLoyaltyHistory(Client c) async {
    final history = await _loyaltyService.getClientHistory(c.id);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${l10n.loyalty} - ${c.name}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Chip(label: Text('${c.loyaltyPoints} points')),
              const SizedBox(height: 12),
              Text(l10n.transactionHistory),
              const SizedBox(height: 8),
              SizedBox(
                height: 220,
                child: history.isEmpty
                    ? Center(child: Text(l10n.noTransaction))
                    : ListView.builder(
                        itemCount: history.length,
                        itemBuilder: (_, i) {
                          final t = history[i];
                          final isEarn = t.type == 'earn';
                          return ListTile(
                            dense: true,
                            leading: Icon(
                              isEarn ? Icons.add_circle : Icons.remove_circle,
                              color: isEarn ? Colors.green : Colors.orange,
                            ),
                            title: Text(isEarn ? '+${t.points} points' : '${t.points} points'),
                            subtitle: Text(
                              '${t.createdAt.day}/${t.createdAt.month}/${t.createdAt.year}',
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l10n.close)),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Client c) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteClient),
        content: Text(l10n.deleteClientConfirm(c.name)),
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
      await _repo.deleteClient(c.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.clients,
      actions: [
        IconButton(icon: const Icon(Icons.add), onPressed: () => _showForm(), tooltip: l10n.newClient),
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
              onChanged: (_) => setState(() => _filtered = _filter(_clients)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? EmptyStatePanel(icon: Icons.people_outline_rounded, title: l10n.noClient)
                    : ListView.separated(
                        itemCount: _filtered.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final c = _filtered[i];
                          return PageSectionCard(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: ListTile(
                              leading: const CircleAvatar(child: Icon(Icons.person)),
                              title: Text(c.name),
                              subtitle: Text(_contactText(c)),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _showForm(c);
                                  if (v == 'loyalty') _showLoyaltyHistory(c);
                                  if (v == 'delete') _confirmDelete(c);
                                },
                                itemBuilder: (_) => [
                                  PopupMenuItem(value: 'edit', child: Text(l10n.modify)),
                                  PopupMenuItem(value: 'loyalty', child: Text(l10n.loyaltyHistory)),
                                  PopupMenuItem(value: 'delete', child: Text(l10n.delete)),
                                ],
                              ),
                              onTap: () => _showForm(c),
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

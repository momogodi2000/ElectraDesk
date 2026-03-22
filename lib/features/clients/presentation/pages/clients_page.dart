import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/clients/data/client_repository.dart';
import 'package:electradesk/features/clients/presentation/widgets/client_form_dialog.dart';
import 'package:electradesk/features/loyalty/data/loyalty_service.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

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
    return parts.join(' • ');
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
    _load();
  }

  Future<void> _showLoyaltyHistory(Client c) async {
    final history = await _loyaltyService.getClientHistory(c.id);
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.card_giftcard),
            const SizedBox(width: 8),
            Text('Fidélité - ${c.name}'),
          ],
        ),
        content: SizedBox(
          width: 400,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Chip(
                  avatar: const Icon(Icons.stars, color: Colors.amber, size: 20),
                  label: Text('${c.loyaltyPoints} points'),
                ),
                const SizedBox(height: 16),
                Text(
                  'Historique des transactions',
                  style: Theme.of(ctx).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 200,
                  child: history.isEmpty
                      ? const Center(child: Text('Aucune transaction'))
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
                              size: 24,
                            ),
                            title: Text(
                              isEarn ? '+${t.points} points' : '${t.points} points',
                              style: TextStyle(
                                color: isEarn ? Colors.green : Colors.orange,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            subtitle: Text(
                              '${t.createdAt.day}/${t.createdAt.month}/${t.createdAt.year}'
                              '${t.amount > 0 ? ' • ${t.amount.toStringAsFixed(0)} FCFA' : ''}',
                              style: Theme.of(ctx).textTheme.bodySmall,
                            ),
                          );
                        },
                      ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(Client c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le client'),
        content: Text('Supprimer ${c.name} ?'),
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
      await _repo.deleteClient(c.id);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Clients',
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
          tooltip: 'Nouveau client',
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => setState(() => _filtered = _filter(_clients)),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filtered.isEmpty
                    ? Center(
                        child: Text(
                          'Aucun client',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _filtered.length,
                        itemBuilder: (_, i) {
                          final c = _filtered[i];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: const CircleAvatar(
                                child: Icon(Icons.person),
                              ),
                              title: Text(c.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_contactText(c)),
                                  if (c.loyaltyPoints > 0)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        children: [
                                          Icon(Icons.stars,
                                              size: 14,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary),
                                          const SizedBox(width: 4),
                                          Text(
                                            '${c.loyaltyPoints} pts fidélité',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (v) {
                                  if (v == 'edit') _showForm(c);
                                  if (v == 'loyalty') _showLoyaltyHistory(c);
                                  if (v == 'delete') _confirmDelete(c);
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: Row(
                                      children: [
                                        Icon(Icons.edit),
                                        SizedBox(width: 8),
                                        Text('Modifier'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'loyalty',
                                    child: Row(
                                      children: [
                                        Icon(Icons.card_giftcard),
                                        SizedBox(width: 8),
                                        Text('Fidélité / Historique'),
                                      ],
                                    ),
                                  ),
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('Supprimer',
                                            style:
                                                TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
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

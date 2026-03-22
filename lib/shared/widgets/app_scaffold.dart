import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/connectivity_provider.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

class AppScaffold extends ConsumerWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions,
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: Row(
        children: [
          NavigationDrawer(
            onSelect: (path) => context.go(path),
            onLogout: () {
              ref.read(authNotifierProvider.notifier).logout();
              context.go('/login');
            },
          ),
          Expanded(
            child: Column(
              children: [
                AppBar(
                  title: Text(title),
                  actions: [
                    if (actions != null) ...actions!,
                  ],
                ),
                const _OfflineBanner(),
                Expanded(child: child),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflineBanner extends ConsumerWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectivity = ref.watch(isOnlineProvider);
    return connectivity.when(
      data: (isOnline) {
        if (isOnline) return const SizedBox.shrink();
        return Material(
          color: Colors.orange.shade700,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.cloud_off, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Mode hors ligne - Données locales uniquement',
                    style: TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}

class NavigationDrawer extends StatelessWidget {
  const NavigationDrawer({
    super.key,
    required this.onSelect,
    required this.onLogout,
  });

  final void Function(String path) onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 240,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const DrawerHeader(
              decoration: BoxDecoration(
                color: Colors.blue,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Icon(Icons.store, size: 48, color: Colors.white),
                  SizedBox(height: 8),
                  Text(
                    'ElectraDesk',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard),
              title: const Text('Tableau de bord'),
              onTap: () => onSelect('/'),
            ),
            ListTile(
              leading: const Icon(Icons.point_of_sale),
              title: const Text('Point de vente'),
              onTap: () => onSelect('/pos'),
            ),
            ListTile(
              leading: const Icon(Icons.inventory),
              title: const Text('Stock'),
              onTap: () => onSelect('/stock'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: const Text('Produits'),
              onTap: () => onSelect('/products'),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: const Text('Clients'),
              onTap: () => onSelect('/clients'),
            ),
            ListTile(
              leading: const Icon(Icons.business),
              title: const Text('Fournisseurs'),
              onTap: () => onSelect('/suppliers'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: const Text('Commandes fournisseurs'),
              onTap: () => onSelect('/purchase-orders'),
            ),
            ListTile(
              leading: const Icon(Icons.local_offer),
              title: const Text('Promotions'),
              onTap: () => onSelect('/promotions'),
            ),
            ListTile(
              leading: const Icon(Icons.warehouse),
              title: const Text('Entrepôts'),
              onTap: () => onSelect('/warehouses'),
            ),
            ListTile(
              leading: const Icon(Icons.payments),
              title: const Text('Dépenses'),
              onTap: () => onSelect('/expenses'),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: const Text('Caisse'),
              onTap: () => onSelect('/cash'),
            ),
            ListTile(
              leading: const Icon(Icons.assessment),
              title: const Text('Comptabilité'),
              onTap: () => onSelect('/accounting'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.backup),
              title: const Text('Sauvegarde'),
              onTap: () => onSelect('/backup'),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: const Text('Paramètres'),
              onTap: () => onSelect('/settings'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Déconnexion'),
              onTap: onLogout,
            ),
          ],
        ),
    );
  }
}

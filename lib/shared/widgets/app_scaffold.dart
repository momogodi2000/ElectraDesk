import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/connectivity_provider.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../l10n/app_localizations.dart';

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
      error: (_, _) => const SizedBox.shrink(),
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
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    return Container(
      width: 260,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: ListView(
          padding: EdgeInsets.zero,
          children: [
            DrawerHeader(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: 0.85),
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.store_rounded, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'ElectraDesk',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    'Gestion Boutique',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text(
                'PRINCIPAL',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.dashboard_rounded),
              title: Text(l10n.dashboard),
              onTap: () => onSelect('/'),
            ),
            ListTile(
              leading: const Icon(Icons.point_of_sale_rounded),
              title: Text(l10n.pos),
              onTap: () => onSelect('/pos'),
            ),
            ListTile(
              leading: const Icon(Icons.inventory),
              title: Text(l10n.stock),
              onTap: () => onSelect('/stock'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag),
              title: Text(l10n.products),
              onTap: () => onSelect('/products'),
            ),
            ListTile(
              leading: const Icon(Icons.people),
              title: Text(l10n.clients),
              onTap: () => onSelect('/clients'),
            ),
            ListTile(
              leading: const Icon(Icons.business),
              title: Text(l10n.suppliers),
              onTap: () => onSelect('/suppliers'),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart),
              title: Text(l10n.purchaseOrders),
              onTap: () => onSelect('/purchase-orders'),
            ),
            ListTile(
              leading: const Icon(Icons.local_offer),
              title: Text(l10n.promotions),
              onTap: () => onSelect('/promotions'),
            ),
            ListTile(
              leading: const Icon(Icons.warehouse),
              title: Text(l10n.warehouses),
              onTap: () => onSelect('/warehouses'),
            ),
            ListTile(
              leading: const Icon(Icons.payments),
              title: Text(l10n.expenses),
              onTap: () => onSelect('/expenses'),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_wallet),
              title: Text(l10n.cash),
              onTap: () => onSelect('/cash'),
            ),
            ListTile(
              leading: const Icon(Icons.assessment),
              title: Text(l10n.accounting),
              onTap: () => onSelect('/accounting'),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.backup),
              title: Text(l10n.backup),
              onTap: () => onSelect('/backup'),
            ),
            ListTile(
              leading: const Icon(Icons.settings),
              title: Text(l10n.settings),
              onTap: () => onSelect('/settings'),
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n.logout),
              onTap: onLogout,
            ),
          ],
        ),
    );
  }
}

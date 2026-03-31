import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';

import '../../core/network/connectivity_provider.dart';
import '../../core/network/data_mode.dart';
import '../../core/network/network_mode_provider.dart';
import '../../core/security/session_service.dart';
import '../../core/security/session_lock_provider.dart';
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
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colorScheme.surface,
              colorScheme.primary.withValues(alpha: 0.04),
              colorScheme.surfaceContainerLowest,
            ],
          ),
        ),
        child: Row(
          children: [
            NavigationDrawer(
              onSelect: (path) => context.go(path),
              onLogout: () {
                ref.read(authNotifierProvider.notifier).logout();
                context.go('/login');
              },
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withValues(alpha: 0.92),
                      border: Border.all(
                        color: colorScheme.outline.withValues(alpha: 0.12),
                      ),
                    ),
                    child: Column(
                      children: [
                        AppBar(
                          title: Text(title),
                          actions: [
                            const _LanStatusChip(),
                            if (actions != null) ...actions!,
                          ],
                        ),
                        const _SessionGuardBar(),
                        const _OfflineBanner(),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: child,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SessionGuardBar extends ConsumerStatefulWidget {
  const _SessionGuardBar();

  @override
  ConsumerState<_SessionGuardBar> createState() => _SessionGuardBarState();
}

class _SessionGuardBarState extends ConsumerState<_SessionGuardBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 10), (_) async {
      final user = ref.read(authNotifierProvider).valueOrNull;
      if (user == null) return;
      if (await SessionService.isExpired()) {
        if (!mounted) return;
        ref.read(sessionLockProvider.notifier).lock();
        if (!context.mounted) return;
        context.go('/lock');
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class _LanStatusChip extends ConsumerWidget {
  const _LanStatusChip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(networkModeStatusProvider);
    return statusAsync.when(
      data: (status) {
        final l10n = AppLocalizations.of(context)!;
        final colorScheme = Theme.of(context).colorScheme;
        final isMaster = status.mode == DataMode.localMaster;
        final connected = isMaster || status.connected;
        final label = isMaster
            ? l10n.lanMasterChip(status.masterPort)
            : connected
                ? l10n.lanClientChip(status.masterIp, status.masterPort)
                : l10n.lanClientOffline;
        final bgColor = connected
            ? colorScheme.primaryContainer
            : colorScheme.errorContainer;
        final fgColor = connected
            ? colorScheme.onPrimaryContainer
            : colorScheme.onErrorContainer;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Chip(
            label: Text(label),
            avatar: Icon(
              connected ? Icons.lan_rounded : Icons.cloud_off_rounded,
              size: 16,
              color: fgColor,
            ),
            side: BorderSide.none,
            backgroundColor: bgColor,
            labelStyle: TextStyle(
              color: fgColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, _) => const SizedBox.shrink(),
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
                    AppLocalizations.of(context)!.offlineLocalOnly,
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

class NavigationDrawer extends ConsumerWidget {
  const NavigationDrawer({
    super.key,
    required this.onSelect,
    required this.onLogout,
  });

  final void Function(String path) onSelect;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final user = ref.watch(authNotifierProvider).valueOrNull;
    final canManageUsers = user?.role.name.toLowerCase() == 'master';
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
                    l10n.appName,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    l10n.appFullName,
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
                l10n.mainSection,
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
              leading: const Icon(Icons.assignment_return_outlined),
              title: const Text('Retours & SAV'), // l10n-exempt
              onTap: () => onSelect('/returns'),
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
            if (canManageUsers)
              ListTile(
                leading: const Icon(Icons.public_rounded),
                title: const Text('Catalogue'), // l10n-exempt
                onTap: () => onSelect('/catalog-admin'),
              ),
            if (canManageUsers)
              ListTile(
                leading: const Icon(Icons.manage_accounts_rounded),
                title: Text(l10n.manageUsers),
                onTap: () => onSelect('/users'),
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


import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounting/presentation/pages/accounting_page.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/backup/presentation/pages/backup_page.dart';
import '../features/cash/presentation/pages/cash_page.dart';
import '../features/clients/presentation/pages/clients_page.dart';
import '../features/dashboard/presentation/pages/dashboard_page.dart';
import '../features/expenses/presentation/pages/expenses_page.dart';
import '../features/pos/presentation/pages/pos_page.dart';
import '../features/products/presentation/pages/products_page.dart';
import '../features/promotions/presentation/pages/promotions_page.dart';
import '../features/purchase_orders/presentation/pages/purchase_orders_page.dart';
import '../features/settings/presentation/pages/report_config_page.dart';
import '../features/settings/presentation/pages/settings_page.dart';
import '../features/setup/presentation/pages/setup_page.dart';
import '../features/stock/presentation/pages/stock_page.dart';
import '../features/suppliers/presentation/pages/suppliers_page.dart';
import '../features/warehouses/presentation/pages/warehouses_page.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    debugLogDiagnostics: true,
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final isLoggedIn = authState.valueOrNull != null;
      final isSplash = state.matchedLocation == '/splash';
      final isSetup = state.matchedLocation == '/setup';
      final isLogin = state.matchedLocation == '/login';
      final isForgotPassword = state.matchedLocation == '/forgot-password';
      final isAuthRoute = isSplash || isSetup || isLogin || isForgotPassword;

      if (isAuthRoute) return null;
      if (!isLoggedIn) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (c, s) => const SplashPage()),
      GoRoute(path: '/setup', builder: (c, s) => const SetupPage()),
      GoRoute(path: '/login', builder: (c, s) => const LoginPage()),
      GoRoute(path: '/forgot-password', builder: (c, s) => const ForgotPasswordPage()),
      GoRoute(path: '/', builder: (c, s) => const DashboardPage()),
      GoRoute(path: '/pos', builder: (c, s) => const PosPage()),
      GoRoute(path: '/stock', builder: (c, s) => const StockPage()),
      GoRoute(path: '/products', builder: (c, s) => const ProductsPage()),
      GoRoute(path: '/clients', builder: (c, s) => const ClientsPage()),
      GoRoute(path: '/suppliers', builder: (c, s) => const SuppliersPage()),
      GoRoute(path: '/purchase-orders', builder: (c, s) => const PurchaseOrdersPage()),
      GoRoute(path: '/promotions', builder: (c, s) => const PromotionsPage()),
      GoRoute(path: '/expenses', builder: (c, s) => const ExpensesPage()),
      GoRoute(path: '/warehouses', builder: (c, s) => const WarehousesPage()),
      GoRoute(path: '/cash', builder: (c, s) => const CashPage()),
      GoRoute(path: '/accounting', builder: (c, s) => const AccountingPage()),
      GoRoute(path: '/backup', builder: (c, s) => const BackupPage()),
      GoRoute(path: '/settings', builder: (c, s) => const SettingsPage()),
      GoRoute(
        path: '/settings/report-config',
        builder: (c, s) => const ReportConfigPage(),
      ),
    ],
  );
});

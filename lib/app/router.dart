import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/accounting/presentation/pages/accounting_page.dart';
import '../features/auth/presentation/pages/forgot_password_page.dart';
import '../features/auth/presentation/pages/login_page.dart';
import '../features/auth/presentation/pages/splash_page.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/auth/domain/entities/user_entity.dart';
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
import '../features/onboarding/presentation/pages/welcome_language_page.dart';
import '../features/users/presentation/pages/users_page.dart';
import '../features/catalog/presentation/pages/catalog_admin_page.dart';
import '../features/returns/presentation/pages/returns_page.dart';
import '../features/auth/presentation/pages/lock_page.dart';
import '../core/security/session_lock_provider.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/welcome-language',
    debugLogDiagnostics: true,
    redirect: (context, state) async {
      final authState = ref.read(authNotifierProvider);
      final locked = ref.read(sessionLockProvider);
      final isLoggedIn = authState.valueOrNull != null;
      final isMaster = authState.valueOrNull?.role == UserRole.master;
      final isSplash = state.matchedLocation == '/splash';
      final isSetup = state.matchedLocation == '/setup';
      final isLogin = state.matchedLocation == '/login';
      final isForgotPassword = state.matchedLocation == '/forgot-password';
      final isWelcomeLanguage = state.matchedLocation == '/welcome-language';
      final isUsers = state.matchedLocation == '/users';
      final isCatalogAdmin = state.matchedLocation == '/catalog-admin';
      final isReturns = state.matchedLocation == '/returns';
      final isLock = state.matchedLocation == '/lock';
      final isAuthRoute =
          isWelcomeLanguage || isSplash || isSetup || isLogin || isForgotPassword;

      final languageDone = await WelcomeLanguagePage.isDone();
      if (!languageDone && !isWelcomeLanguage) return '/welcome-language';
      if (languageDone && isWelcomeLanguage) return '/splash';

      if (isAuthRoute) return null;
      if (!isLoggedIn) return '/login';
      if (locked && !isLock) return '/lock';
      if (!locked && isLock) return '/';
      if (isUsers && !isMaster) return '/';
      if (isCatalogAdmin && !isMaster) return '/';
      if (isReturns && !isLoggedIn) return '/login';
      return null;
    },
    routes: [
      GoRoute(path: '/welcome-language', builder: (c, s) => const WelcomeLanguagePage()),
      GoRoute(path: '/splash', builder: (c, s) => const SplashPage()),
      GoRoute(path: '/setup', builder: (c, s) => const SetupPage()),
      GoRoute(path: '/login', builder: (c, s) => const LoginPage()),
      GoRoute(path: '/forgot-password', builder: (c, s) => const ForgotPasswordPage()),
      GoRoute(path: '/', builder: (c, s) => const DashboardPage()),
      GoRoute(path: '/users', builder: (c, s) => const UsersPage()),
      GoRoute(path: '/catalog-admin', builder: (c, s) => const CatalogAdminPage()),
      GoRoute(path: '/returns', builder: (c, s) => const ReturnsPage()),
      GoRoute(path: '/lock', builder: (c, s) => const LockPage()),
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

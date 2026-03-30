import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/features/dashboard/data/dashboard_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/expenses/data/expense_repository.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  final _repo = DashboardRepository();
  double _todaySales = 0;
  int _todayCount = 0;
  double _monthExpenses = 0;
  int _lowStock = 0;
  double _cashBalance = 0;
  bool _hasOpenCash = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final now = DateTime.now();
    final monthStart = DateTime(now.year, now.month, 1);
    final monthEnd = DateTime(now.year, now.month + 1, 0);
    _todaySales = await _repo.getTodaySales();
    _todayCount = await _repo.getTodaySalesCount();
    _monthExpenses = await ExpenseRepository().getTotalInRange(monthStart, monthEnd);
    _lowStock = await _repo.getLowStockCount();
    _hasOpenCash = await _repo.hasOpenCashSession();
    _cashBalance = _hasOpenCash ? await _repo.getOpenCashBalance() : 0;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.dashboard,
      child: RefreshIndicator(
        onRefresh: _load,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PageHeader(
                      title: l10n.dashboard,
                      subtitle: l10n.welcome,
                    ),
                    if (_lowStock > 0) ...[
                      const SizedBox(height: 16),
                      PageSectionCard(
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.lowStockWarning(_lowStock),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            TextButton(
                              onPressed: () => context.go('/stock'),
                              child: Text(l10n.viewStock),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        MetricTile(
                          title: l10n.salesToday,
                          value: CurrencyFormatter.formatXaf(_todaySales),
                          icon: Icons.trending_up,
                        ),
                        MetricTile(
                          title: l10n.salesCountToday,
                          value: '$_todayCount',
                          icon: Icons.shopping_cart,
                        ),
                        MetricTile(
                          title: 'Stock faible',
                          value: '$_lowStock',
                          icon: Icons.warning,
                          highlight: _lowStock > 0,
                        ),
                        MetricTile(
                          title: _hasOpenCash ? 'Solde caisse' : 'Caisse',
                          value: _hasOpenCash
                              ? CurrencyFormatter.formatXaf(_cashBalance)
                              : l10n.closed,
                          icon: Icons.account_balance_wallet,
                        ),
                        MetricTile(
                          title: l10n.monthExpenses,
                          value: CurrencyFormatter.formatXaf(_monthExpenses),
                          icon: Icons.receipt_long,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

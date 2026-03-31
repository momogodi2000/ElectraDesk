import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';
import 'package:electradesk/features/accounting/data/sales_export_service.dart';
import 'package:electradesk/features/accounting/data/sales_report_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AccountingPage extends ConsumerStatefulWidget {
  const AccountingPage({super.key});

  @override
  ConsumerState<AccountingPage> createState() => _AccountingPageState();
}

class _AccountingPageState extends ConsumerState<AccountingPage> {
  final _repo = AccountingRepository();
  final _exportService = SalesExportService();
  final _reportService = SalesReportService();

  DateTime _start = DateTime.now().subtract(const Duration(days: 30));
  DateTime _end = DateTime.now();

  List<Sale> _sales = [];
  double _total = 0;

  bool _loading = true;
  bool _exporting = false;
  bool _printing = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _sales = await _repo.getSalesInRange(_start, _end);
    _total = await _repo.getTotalSalesInRange(_start, _end);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _pickDateRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _start, end: _end),
    );

    if (range != null) {
      setState(() {
        _start = range.start;
        _end = range.end;
      });
      await _load();
    }
  }

  Future<void> _exportExcel() async {
    final l10n = AppLocalizations.of(context)!;

    setState(() => _exporting = true);
    try {
      final path = await _exportService.exportWithPicker(_start, _end);
      if (!mounted) return;

      if (path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.accountingExportSuccess(path)),
            backgroundColor: Colors.green,
          ),
        );
      } else if (_sales.isEmpty) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.noSale)));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _printReport() async {
    final l10n = AppLocalizations.of(context)!;

    setState(() => _printing = true);
    try {
      await _reportService.printReport(_start, _end);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${l10n.error}: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.accounting,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PageSectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: PageHeader(
                                  title: l10n.accounting,
                                  subtitle:
                                      '${_formatDate(_start)} - ${_formatDate(_end)}',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _pickDateRange,
                                icon: const Icon(Icons.date_range_rounded),
                                label: Text(l10n.filter),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              MetricTile(
                                title: l10n.revenue,
                                value: CurrencyFormatter.formatXaf(_total),
                                icon: Icons.trending_up_rounded,
                              ),
                              MetricTile(
                                title: l10n.sales,
                                value: '${_sales.length}',
                                icon: Icons.receipt_long_rounded,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: _exporting ? null : _exportExcel,
                                icon: _exporting
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.download_rounded),
                                label: Text(l10n.exportExcel),
                              ),
                              FilledButton.tonalIcon(
                                onPressed: _printing ? null : _printReport,
                                icon: _printing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.print_rounded),
                                label: Text(l10n.printReport),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    PageSectionCard(
                      child: Row(
                        children: [
                          Expanded(
                            child: PageHeader(
                              title: l10n.sales,
                              subtitle: l10n.salesCount(_sales.length),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    _sales.isEmpty
                        ? EmptyStatePanel(
                            icon: Icons.receipt_long_rounded,
                            title: l10n.noSale,
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _sales.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final sale = _sales[i];
                              return PageSectionCard(
                                padding: const EdgeInsets.all(10),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Icons.receipt),
                                  ),
                                  title: Text(sale.invoiceNumber),
                                  subtitle: Text(_formatDate(sale.createdAt)),
                                  trailing: Text(
                                    CurrencyFormatter.formatXaf(sale.totalTtc),
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              );
                            },
                          ),
                  ],
                ),
              ),
            ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

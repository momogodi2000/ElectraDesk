import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/expenses/data/expense_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/expenses/presentation/widgets/expense_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

class _ExpensesPageState extends ConsumerState<ExpensesPage> {
  final _repo = ExpenseRepository();
  List<Expense> _list = [];
  double _total = 0;
  DateTime _rangeStart = DateTime.now().subtract(const Duration(days: 30));
  DateTime _rangeEnd = DateTime.now();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _list = await _repo.getExpensesInRange(_rangeStart, _rangeEnd);
    _total = await _repo.getTotalInRange(_rangeStart, _rangeEnd);
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showForm([Expense? expense]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ExpenseFormDialog(expense: expense),
    );
    if (result == null || !mounted) return;
    if (result is ExpensesCompanion) {
      await _repo.insertExpense(result);
    } else if (result is Expense) {
      await _repo.updateExpense(result);
    }
    await _load();
  }

  Future<void> _pickRange() async {
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      initialDateRange: DateTimeRange(start: _rangeStart, end: _rangeEnd),
    );
    if (range != null && mounted) {
      setState(() {
        _rangeStart = range.start;
        _rangeEnd = range.end;
      });
      await _load();
    }
  }

  Future<void> _delete(Expense expense) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteExpense),
        content: Text('${expense.category} - ${CurrencyFormatter.formatXaf(expense.amount)} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await _repo.deleteExpense(expense.id);
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.expenses,
      actions: [
        TextButton.icon(
          onPressed: _pickRange,
          icon: const Icon(Icons.date_range, size: 18),
          label: Text(
            '${_rangeStart.day}/${_rangeStart.month} - ${_rangeEnd.day}/${_rangeEnd.month}',
          ),
        ),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                PageSectionCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: PageHeader(
                          title: l10n.expenses,
                          subtitle: '${_list.length} item(s) in selected range',
                        ),
                      ),
                      MetricTile(
                        title: 'Total range',
                        value: CurrencyFormatter.formatXaf(_total),
                        icon: Icons.payments_rounded,
                        highlight: _total > 0,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: _list.isEmpty
                      ? EmptyStatePanel(
                          icon: Icons.money_off_csred_rounded,
                          title: l10n.noExpense,
                          action: FilledButton.icon(
                            onPressed: () => _showForm(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add expense'),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(8),
                          itemCount: _list.length,
                          itemBuilder: (_, i) {
                            final expense = _list[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: PageSectionCard(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: ListTile(
                                  leading: const CircleAvatar(
                                    child: Icon(Icons.payments),
                                  ),
                                  title: Text(expense.category),
                                  subtitle: Text(
                                    '${expense.date.day}/${expense.date.month}/${expense.date.year}${expense.reason != null && expense.reason!.isNotEmpty ? ' - ${expense.reason}' : ''}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        CurrencyFormatter.formatXaf(expense.amount),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 20),
                                        onPressed: () => _showForm(expense),
                                      ),
                                      IconButton(
                                        icon: const Icon(Icons.delete, size: 20),
                                        onPressed: () => _delete(expense),
                                      ),
                                    ],
                                  ),
                                ),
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

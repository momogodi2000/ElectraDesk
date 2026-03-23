import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/expenses/data/expense_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/expenses/presentation/widgets/expense_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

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
    setState(() => _loading = false);
  }

  Future<void> _showForm([Expense? e]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => ExpenseFormDialog(expense: e),
    );
    if (result == null || !mounted) return;
    if (result is ExpensesCompanion) {
      await _repo.insertExpense(result);
    } else if (result is Expense) {
      await _repo.updateExpense(result);
    }
    _load();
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
      _load();
    }
  }

  Future<void> _delete(Expense e) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteExpense),
        content: Text('${e.category} - ${CurrencyFormatter.formatXaf(e.amount)} ?'),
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
      await _repo.deleteExpense(e.id);
      _load();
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
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Card(
                    color: Colors.red.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total période'),
                          Text(
                            CurrencyFormatter.formatXaf(_total),
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red.shade800,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: _list.isEmpty
                      ? Center(child: Text(l10n.noExpense))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _list.length,
                          itemBuilder: (_, i) {
                            final e = _list[i];
                            return Card(
                              child: ListTile(
                                leading: const CircleAvatar(
                                  child: Icon(Icons.payments),
                                ),
                                title: Text(e.category),
                                subtitle: Text(
                                  '${e.date.day}/${e.date.month}/${e.date.year}${e.reason != null && e.reason!.isNotEmpty ? ' - ${e.reason}' : ''}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      CurrencyFormatter.formatXaf(e.amount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit, size: 20),
                                      onPressed: () => _showForm(e),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, size: 20),
                                      onPressed: () => _delete(e),
                                    ),
                                  ],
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

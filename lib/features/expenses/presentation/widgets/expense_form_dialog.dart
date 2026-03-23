import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ExpenseFormDialog extends ConsumerStatefulWidget {
  const ExpenseFormDialog({super.key, this.expense});

  final Expense? expense;

  @override
  ConsumerState<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends ConsumerState<ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _categoryController;
  late final TextEditingController _amountController;
  late final TextEditingController _reasonController;
  late DateTime _date;

  static const _categories = [
    'Loyer',
    'Électricité',
    'Eau',
    'Transport',
    'Fournitures',
    'Salaires',
    'Autres',
  ];

  @override
  void initState() {
    super.initState();
    final e = widget.expense;
    _categoryController = TextEditingController(text: e?.category ?? '');
    _amountController = TextEditingController(
      text: e != null ? e.amount.toString() : '',
    );
    _reasonController = TextEditingController(text: e?.reason ?? '');
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _categoryController.dispose();
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final userId = ref.read(authNotifierProvider).valueOrNull?.id;
    if (userId == null) {
      return AlertDialog(
        title: Text(l10n.error),
        content: Text(l10n.notConnected),
      );
    }
    return AlertDialog(
      title: Text(widget.expense == null ? l10n.newExpense : l10n.editExpense),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Autocomplete<String>(
                  initialValue: TextEditingValue(text: _categoryController.text),
                  optionsBuilder: (t) => _categories
                      .where((c) =>
                          c.toLowerCase().contains(t.text.toLowerCase()))
                      .toList(),
                  onSelected: (v) => _categoryController.text = v,
                  fieldViewBuilder: (_, c, focusNode, callback) => AppTextField(
                    controller: c,
                    decoration: InputDecoration(labelText: l10n.category),
                    onChanged: (v) => _categoryController.text = v,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.requiredField : null,
                  ),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _amountController,
                  decoration: InputDecoration(labelText: l10n.amountFcfa),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.requiredField;
                    if (double.tryParse(v) == null) return l10n.invalidNumber;
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _reasonController,
                  decoration: InputDecoration(
                    labelText: l10n.details,
                    hintText: l10n.optional,
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(l10n.date),
                  subtitle: Text(
                    '${_date.day}/${_date.month}/${_date.year}',
                  ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                    );
                    if (d != null) setState(() => _date = d);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            final amount = double.tryParse(_amountController.text) ?? 0;
            final exp = widget.expense;
            if (exp != null) {
              Navigator.pop(
                context,
                exp.copyWith(
                  category: _categoryController.text.trim(),
                  amount: amount,
                  date: _date,
                  reason: _reasonController.text.trim().isEmpty
                      ? const Value.absent()
                      : Value(_reasonController.text.trim()),
                ),
              );
            } else {
              Navigator.pop(
                context,
                ExpensesCompanion.insert(
                  category: _categoryController.text.trim(),
                  amount: amount,
                  date: _date,
                  reason: _reasonController.text.trim().isEmpty
                      ? const Value.absent()
                      : Value(_reasonController.text.trim()),
                  userId: userId,
                  createdAt: DateTime.now(),
                ),
              );
            }
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

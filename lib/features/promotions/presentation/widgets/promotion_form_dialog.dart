import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';

class PromotionFormDialog extends StatefulWidget {
  const PromotionFormDialog({super.key, this.promotion});

  final Promotion? promotion;

  @override
  State<PromotionFormDialog> createState() => _PromotionFormDialogState();
}

class _PromotionFormDialogState extends State<PromotionFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _valueController;
  String _type = 'pct';
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final p = widget.promotion;
    _codeController = TextEditingController(text: p?.code ?? '');
    _valueController = TextEditingController(
      text: p != null ? p.value.toString() : '',
    );
    _type = p?.type ?? 'pct';
    _startDate = p?.startDate ?? DateTime.now();
    _endDate = p?.endDate ?? DateTime.now().add(const Duration(days: 30));
  }

  @override
  void dispose() {
    _codeController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(widget.promotion == null ? l10n.newPromotion : l10n.editPromotion),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _codeController,
                  decoration: const InputDecoration(
                    labelText: 'Code *',
                    hintText: 'ex: PROMO10',
                  ),
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Obligatoire' : null,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  // ignore: deprecated_member_use
                  value: _type,
                  decoration: InputDecoration(labelText: l10n.type),
                  items: [
                    DropdownMenuItem(value: 'pct', child: Text(l10n.percentage)),
                    DropdownMenuItem(value: 'fixed', child: Text(l10n.fixedAmount)),
                  ],
                  onChanged: (v) => setState(() => _type = v ?? 'pct'),
                ),
                const SizedBox(height: 16),
                AppTextField(
                  controller: _valueController,
                  decoration: InputDecoration(
                    labelText: _type == 'pct' ? l10n.percentageLabel : l10n.amountFcfa,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (v) {
                    if (v == null || v.isEmpty) return l10n.requiredField;
                    final n = double.tryParse(v);
                    if (n == null || n < 0) return l10n.invalidNumber;
                    if (_type == 'pct' && n > 100) return 'Max 100%';
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: Text(l10n.start),
                  subtitle: Text(
                    '${_startDate.day}/${_startDate.month}/${_startDate.year}',
                  ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _startDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _startDate = d);
                  },
                ),
                ListTile(
                  title: Text(l10n.end),
                  subtitle: Text(
                    '${_endDate.day}/${_endDate.month}/${_endDate.year}',
                  ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: _endDate,
                      firstDate: _startDate,
                      lastDate: DateTime(2030),
                    );
                    if (d != null) setState(() => _endDate = d);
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
            final value = double.tryParse(_valueController.text) ?? 0;
            final p = widget.promotion;
            if (p != null) {
              Navigator.pop(
                context,
                p.copyWith(
                  code: _codeController.text.trim(),
                  type: _type,
                  value: value,
                  startDate: _startDate,
                  endDate: _endDate,
                ),
              );
            } else {
              Navigator.pop(
                context,
                PromotionsCompanion.insert(
                  code: _codeController.text.trim(),
                  type: _type,
                  value: value,
                  startDate: _startDate,
                  endDate: _endDate,
                  active: const Value(1),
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

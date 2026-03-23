import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/promotions/presentation/widgets/promotion_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class PromotionsPage extends ConsumerStatefulWidget {
  const PromotionsPage({super.key});

  @override
  ConsumerState<PromotionsPage> createState() => _PromotionsPageState();
}

class _PromotionsPageState extends ConsumerState<PromotionsPage> {
  final _repo = PromotionRepository();
  List<Promotion> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    _list = await _repo.getAllPromotions();
    setState(() => _loading = false);
  }

  Future<void> _showForm([Promotion? p]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => PromotionFormDialog(promotion: p),
    );
    if (result != null && mounted) _load();
  }

  Future<void> _toggleActive(Promotion p) async {
    await _repo.updatePromotion(
      p.copyWith(active: p.active == 1 ? 0 : 1),
    );
    if (mounted) _load();
  }

  Future<void> _delete(Promotion p) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deletePromotion),
        content: Text(l10n.deletePromotionConfirm(p.code)),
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
      await _repo.deletePromotion(p.id);
      _load();
    }
  }

  String _formatValue(Promotion p) {
    if (p.type == 'pct') return '${p.value}%';
    return CurrencyFormatter.formatXaf(p.value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: l10n.promotions,
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => _showForm(),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _list.isEmpty
              ? Center(child: Text(l10n.noPromotion))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final p = _list[i];
                    final isActive = p.active == 1;
                    final now = DateTime.now();
                    final valid = (p.startDate.isBefore(now) ||
                            p.startDate.isAtSameMomentAs(now)) &&
                        p.endDate.isAfter(now);
                    return Card(
                      child: ListTile(
                        title: Text(
                          p.code,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isActive && valid
                                ? Colors.green
                                : Colors.grey,
                          ),
                        ),
                        subtitle: Text(
                          '${_formatValue(p)} • ${p.startDate.day}/${p.startDate.month}/${p.startDate.year} - ${p.endDate.day}/${p.endDate.month}/${p.endDate.year}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                isActive ? Icons.toggle_on : Icons.toggle_off,
                                color: isActive ? Colors.green : Colors.grey,
                              ),
                              onPressed: () => _toggleActive(p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.edit),
                              onPressed: () => _showForm(p),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              onPressed: () => _delete(p),
                            ),
                          ],
                        ),
                        onTap: () => _showForm(p),
                      ),
                    );
                  },
                ),
    );
  }
}

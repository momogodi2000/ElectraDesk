import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/promotions/data/promotion_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/features/promotions/presentation/widgets/promotion_form_dialog.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';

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
    if (!mounted) return;
    setState(() => _loading = false);
  }

  Future<void> _showForm([Promotion? promotion]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) => PromotionFormDialog(promotion: promotion),
    );
    if (result != null && mounted) {
      await _load();
    }
  }

  Future<void> _toggleActive(Promotion promotion) async {
    await _repo.updatePromotion(
      promotion.copyWith(active: promotion.active == 1 ? 0 : 1),
    );
    if (mounted) {
      await _load();
    }
  }

  Future<void> _delete(Promotion promotion) async {
    final l10n = AppLocalizations.of(context)!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deletePromotion),
        content: Text(l10n.deletePromotionConfirm(promotion.code)),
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
      await _repo.deletePromotion(promotion.id);
      await _load();
    }
  }

  String _formatValue(Promotion promotion) {
    if (promotion.type == 'pct') return '${promotion.value}%';
    return CurrencyFormatter.formatXaf(promotion.value);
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
              ? EmptyStatePanel(
                  icon: Icons.sell_outlined,
                  title: l10n.noPromotion,
                  action: FilledButton.icon(
                    onPressed: () => _showForm(),
                    icon: const Icon(Icons.add),
                    label: const Text('Add promotion'),
                  ),
                )
              : Column(
                  children: [
                    PageSectionCard(
                      child: PageHeader(
                        title: l10n.promotions,
                        subtitle: '${_list.where((p) => p.active == 1).length} active promotion(s)',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(8),
                        itemCount: _list.length,
                        itemBuilder: (_, i) {
                          final promotion = _list[i];
                          final isActive = promotion.active == 1;
                          final now = DateTime.now();
                          final valid = (promotion.startDate.isBefore(now) ||
                                  promotion.startDate.isAtSameMomentAs(now)) &&
                              promotion.endDate.isAfter(now);
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: PageSectionCard(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              child: ListTile(
                                title: Text(
                                  promotion.code,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isActive && valid
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                ),
                                subtitle: Text(
                                  '${_formatValue(promotion)} | ${promotion.startDate.day}/${promotion.startDate.month}/${promotion.startDate.year} - ${promotion.endDate.day}/${promotion.endDate.month}/${promotion.endDate.year}',
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: Icon(
                                        isActive ? Icons.toggle_on : Icons.toggle_off,
                                        color: isActive ? Colors.green : Colors.grey,
                                      ),
                                      onPressed: () => _toggleActive(promotion),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () => _showForm(promotion),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () => _delete(promotion),
                                    ),
                                  ],
                                ),
                                onTap: () => _showForm(promotion),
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

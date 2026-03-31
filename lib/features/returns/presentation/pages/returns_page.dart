import 'package:electradesk/features/returns/data/return_repository.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:flutter/material.dart';

class ReturnsPage extends StatefulWidget {
  const ReturnsPage({super.key});

  @override
  State<ReturnsPage> createState() => _ReturnsPageState();
}

class _ReturnsPageState extends State<ReturnsPage> {
  final _repo = ReturnRepository();
  bool _loading = true;
  String? _error;
  List<ReturnCaseRow> _items = const [];
  double _totalRefund = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await _repo.listReturns();
      if (!mounted) return;
      final total = list.fold<double>(0, (s, r) => s + r.refundAmount);
      setState(() {
        _items = list;
        _totalRefund = total;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _create() async {
    final l10n = AppLocalizations.of(context)!;
    final invoiceCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    SaleForReturn? sale;
    final selectedQty = <int, int>{};

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Retours & SAV'), // l10n-exempt
        content: SizedBox(
          width: 520,
          child: StatefulBuilder(
            builder: (ctx, setDlg) {
              Future<void> loadSale() async {
                final s = await _repo.loadSaleForReturn(invoiceCtrl.text.trim());
                sale = s;
                selectedQty.clear();
                if (s != null) {
                  for (final it in s.items) {
                    if (it.maxReturnable > 0) {
                      selectedQty[it.productId] = 0;
                    }
                  }
                }
                setDlg(() {});
              }

              final items = sale?.items ?? const <ReturnSaleItemRow>[];
              final hasSale = sale != null;

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          controller: invoiceCtrl,
                          decoration: const InputDecoration(labelText: 'Facture (FAC-...)'),
                          onSubmitted: (_) => loadSale(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: loadSale,
                        child: const Text('Charger'), // l10n-exempt
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AppTextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(labelText: 'Motif'),
                  ),
                  const Divider(height: 20),
                  if (!hasSale)
                    const Text('Saisis une facture puis clique sur “Charger”.') // l10n-exempt
                  else if (items.isEmpty)
                    const Text('Aucune ligne de vente trouvée.') // l10n-exempt
                  else
                    SizedBox(
                      height: 260,
                      child: ListView.separated(
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final it = items[i];
                          final max = it.maxReturnable;
                          final cur = selectedQty[it.productId] ?? 0;
                          return ListTile(
                            title: Text(it.designation),
                            subtitle: Text(
                              'Vendu: ${it.qtySold} • Déjà retourné: ${it.qtyAlreadyReturned} • Max: $max',
                            ),
                            trailing: SizedBox(
                              width: 130,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  IconButton(
                                    icon: const Icon(Icons.remove),
                                    onPressed: max <= 0 || cur <= 0
                                        ? null
                                        : () => setDlg(() {
                                              selectedQty[it.productId] = (cur - 1).clamp(0, max);
                                            }),
                                  ),
                                  Text('$cur'),
                                  IconButton(
                                    icon: const Icon(Icons.add),
                                    onPressed: max <= 0 || cur >= max
                                        ? null
                                        : () => setDlg(() {
                                              selectedQty[it.productId] = (cur + 1).clamp(0, max);
                                            }),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(l10n.save)),
        ],
      ),
    );

    if (ok == true) {
      final inv = invoiceCtrl.text.trim();
      final s = sale;
      if (inv.isNotEmpty && s != null) {
        final items = <({int productId, int qty, double unitPrice})>[];
        for (final it in s.items) {
          final qty = selectedQty[it.productId] ?? 0;
          if (qty > 0) {
            items.add((productId: it.productId, qty: qty, unitPrice: it.unitPrice));
          }
        }
        if (items.isEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Choisis au moins un article à retourner.')),
          );
        } else {
          await _repo.createReturn(
            ReturnCreateRequest(
              invoiceNumber: inv,
              reason: reasonCtrl.text.trim(),
              items: items,
            ),
          );
          await _load();
        }
      }
    }

    invoiceCtrl.dispose();
    reasonCtrl.dispose();
  }

  Future<void> _approve(ReturnCaseRow row) async {
    await _repo.approveReturn(row.id);
    await _load();
  }

  Future<void> _reject(ReturnCaseRow row) async {
    await _repo.rejectReturn(row.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppScaffold(
      title: 'Retours & SAV', // l10n-exempt
      actions: [
        IconButton(
          tooltip: l10n.refresh,
          onPressed: _loading ? null : _load,
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: l10n.save,
          onPressed: _loading ? null : _create,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text('${l10n.error}: $_error'))
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.summarize_outlined),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Total remboursements (liste): $_totalRefund', // l10n-exempt
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Expanded(
                      child: ListView.separated(
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (ctx, i) {
                          final r = _items[i];
                          return ListTile(
                            leading: const Icon(Icons.assignment_return_outlined),
                            title: Text(r.invoiceNumber ?? '—'),
                            subtitle: Text('${r.status} • ${r.createdAt.toLocal()}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton.tonal(
                                  onPressed: r.status == 'requested' ? () => _approve(r) : null,
                                  child: const Text('Approuver'), // l10n-exempt
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: r.status == 'requested' ? () => _reject(r) : null,
                                  child: const Text('Rejeter'), // l10n-exempt
                                ),
                              ],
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


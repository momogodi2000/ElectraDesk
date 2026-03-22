import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class CashPage extends ConsumerStatefulWidget {
  const CashPage({super.key});

  @override
  ConsumerState<CashPage> createState() => _CashPageState();
}

class _CashPageState extends ConsumerState<CashPage> {
  final _posService = PosService();
  CashSession? _openSession;
  List<CashMovement> _movements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    setState(() => _loading = true);
    final session = await _posService.getOpenCashSession();
    List<CashMovement> movements = [];
    if (session != null) {
      movements = await (getIt<AppDatabase>().select(getIt<AppDatabase>().cashMovements)
            ..where((m) => m.sessionId.equals(session.id)))
          .get();
    }
    setState(() {
      _openSession = session;
      _movements = movements;
      _loading = false;
    });
  }

  Future<void> _openCash(double openingBalance) async {
    final userId = ref.read(authNotifierProvider).valueOrNull?.id;
    if (userId == null) return;
    final db = getIt<AppDatabase>();
    final now = DateTime.now();
    await db.into(db.cashSessions).insert(
          CashSessionsCompanion.insert(
            openedAt: now,
            openingBalance: openingBalance,
            userId: userId,
            status: 'open',
          ),
        );
    await _loadSession();
  }

  Future<void> _closeCash(double closingBalance) async {
    if (_openSession == null) return;
    final db = getIt<AppDatabase>();
    final now = DateTime.now();
    await (db.update(db.cashSessions)
          ..where((s) => s.id.equals(_openSession!.id)))
        .write(CashSessionsCompanion(
      closedAt: Value(now),
      closingBalance: Value(closingBalance),
      status: Value('closed'),
    ));
    await _loadSession();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Gestion de la Caisse',
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_openSession == null) ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aucune caisse ouverte',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Ouvrez une session de caisse pour enregistrer les transactions.',
                            ),
                            const SizedBox(height: 24),
                            _OpenCashDialog(
                              onOpen: (bal) async {
                                await _openCash(bal);
                                _loadSession();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ] else ...[
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Caisse ouverte',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                FilledButton(
                                  onPressed: () => _showCloseDialog(context),
                                  child: const Text('Fermer la caisse'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Ouverture: ${_formatDate(_openSession!.openedAt)}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            Text(
                              'Fond de caisse: ${CurrencyFormatter.formatXaf(_openSession!.openingBalance)}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Mouvements',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    _movements.isEmpty
                        ? const Card(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Aucun mouvement'),
                            ),
                          )
                        : Card(
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _movements.length,
                              separatorBuilder: (_, __) => const Divider(height: 1),
                              itemBuilder: (context, i) {
                                final m = _movements[i];
                                return ListTile(
                                  title: Text(m.reason ?? m.type),
                                  trailing: Text(
                                    '${m.type == 'in' ? '+' : '-'} ${CurrencyFormatter.formatXaf(m.amount)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: m.type == 'in'
                                          ? Colors.green
                                          : Colors.red,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ],
                ],
              ),
            ),
    );
  }

  void _showCloseDialog(BuildContext context) {
    final controller = TextEditingController(
      text: _openSession!.openingBalance.toString(),
    );
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fermer la caisse'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Solde de clôture (FCFA)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () async {
              final balance = double.tryParse(controller.text) ?? 0;
              Navigator.pop(ctx);
              await _closeCash(balance);
            },
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _OpenCashDialog extends StatefulWidget {
  const _OpenCashDialog({required this.onOpen});

  final Future<void> Function(double balance) onOpen;

  @override
  State<_OpenCashDialog> createState() => _OpenCashDialogState();
}

class _OpenCashDialogState extends State<_OpenCashDialog> {
  final _controller = TextEditingController(text: '0');
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 200,
          child: TextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Fond de caisse (FCFA)',
            ),
          ),
        ),
        const SizedBox(width: 16),
        FilledButton(
          onPressed: _loading
              ? null
              : () async {
                  setState(() => _loading = true);
                  final balance = double.tryParse(_controller.text) ?? 0;
                  await widget.onOpen(balance);
                  setState(() => _loading = false);
                },
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Ouvrir la caisse'),
        ),
      ],
    );
  }
}

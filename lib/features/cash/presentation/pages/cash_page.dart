import 'package:drift/drift.dart' hide Column;
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/auth/presentation/providers/auth_provider.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/app_text_field.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  double get _totalIn => _movements
      .where((m) => m.type == 'in')
      .fold(0.0, (sum, m) => sum + m.amount);

  double get _totalOut => _movements
      .where((m) => m.type != 'in')
      .fold(0.0, (sum, m) => sum + m.amount);

  double get _expectedBalance {
    if (_openSession == null) return 0;
    return _openSession!.openingBalance + _totalIn - _totalOut;
  }

  @override
  void initState() {
    super.initState();
    _loadSession();
  }

  Future<void> _loadSession() async {
    setState(() => _loading = true);
    final session = await _posService.getOpenCashSession();
    var movements = <CashMovement>[];
    if (session != null) {
      final db = getIt<AppDatabase>();
      movements = await (db.select(
        db.cashMovements,
      )..where((m) => m.sessionId.equals(session.id))).get();
    }
    if (!mounted) return;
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
    await db
        .into(db.cashSessions)
        .insert(
          CashSessionsCompanion.insert(
            openedAt: DateTime.now(),
            openingBalance: openingBalance,
            userId: userId,
            status: 'open',
          ),
        );

    await _loadSession();
  }

  Future<void> _closeCash(double closingBalance) async {
    final session = _openSession;
    if (session == null) return;

    final db = getIt<AppDatabase>();
    await (db.update(
      db.cashSessions,
    )..where((s) => s.id.equals(session.id))).write(
      CashSessionsCompanion(
        closedAt: Value(DateTime.now()),
        closingBalance: Value(closingBalance),
        status: const Value('closed'),
      ),
    );

    await _loadSession();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return AppScaffold(
      title: l10n.cash,
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageSectionCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: PageHeader(
                            title: l10n.cash,
                            subtitle: _openSession == null
                                ? l10n.cashNoOpenSession
                                : l10n.cashOpenSession,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (_openSession == null
                                        ? colorScheme.errorContainer
                                        : colorScheme.primaryContainer)
                                    .withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _openSession == null
                                    ? Icons.lock_outline_rounded
                                    : Icons.lock_open_rounded,
                                size: 16,
                                color: _openSession == null
                                    ? colorScheme.onErrorContainer
                                    : colorScheme.onPrimaryContainer,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _openSession == null
                                    ? l10n.cashClose
                                    : l10n.cashOpen,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _openSession == null
                                      ? colorScheme.onErrorContainer
                                      : colorScheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_openSession == null) ...[
                    PageSectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PageHeader(
                            title: l10n.cashNoOpenSession,
                            subtitle: l10n.cashOpenSessionHint,
                          ),
                          const SizedBox(height: 14),
                          _OpenCashSection(onOpen: _openCash),
                        ],
                      ),
                    ),
                  ] else ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        MetricTile(
                          title: l10n.cashOpeningBalance,
                          value: CurrencyFormatter.formatXaf(
                            _openSession!.openingBalance,
                          ),
                          icon: Icons.account_balance_wallet_rounded,
                        ),
                        MetricTile(
                          title: l10n.cashClosingBalance,
                          value: CurrencyFormatter.formatXaf(_expectedBalance),
                          icon: Icons.calculate_rounded,
                        ),
                        MetricTile(
                          title: l10n.movements,
                          value: '${_movements.length}',
                          icon: Icons.swap_horiz_rounded,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    PageSectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: PageHeader(
                                  title: l10n.cashOpenSession,
                                  subtitle:
                                      '${l10n.cashOpenedAt}: ${_formatDate(_openSession!.openedAt)}',
                                ),
                              ),
                              FilledButton(
                                onPressed: () => _showCloseDialog(context),
                                child: Text(l10n.cashClose),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            '${l10n.cashOpenedAt}: ${_formatDate(_openSession!.openedAt)}',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    PageSectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          PageHeader(
                            title: l10n.movements,
                            subtitle:
                                '${_movements.length} ${l10n.movements.toLowerCase()}',
                          ),
                          const SizedBox(height: 8),
                          _movements.isEmpty
                              ? EmptyStatePanel(
                                  icon: Icons.swap_horiz_rounded,
                                  title: l10n.cashNoMovement,
                                )
                              : ListView.separated(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: _movements.length,
                                  separatorBuilder: (_, _) =>
                                      const Divider(height: 1),
                                  itemBuilder: (context, i) {
                                    final movement = _movements[i];
                                    final isIn = movement.type == 'in';
                                    return ListTile(
                                      title: Text(
                                        movement.reason ?? movement.type,
                                      ),
                                      subtitle: Text(
                                        _formatDate(movement.createdAt),
                                      ),
                                      trailing: Text(
                                        '${isIn ? '+' : '-'} ${CurrencyFormatter.formatXaf(movement.amount)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: isIn
                                              ? colorScheme.primary
                                              : colorScheme.error,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }

  void _showCloseDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final controller = TextEditingController(
      text: _expectedBalance.toStringAsFixed(0),
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.cashClose),
        content: AppTextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: l10n.cashClosingBalance),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () async {
              final balance = double.tryParse(controller.text) ?? 0;
              Navigator.pop(ctx);
              await _closeCash(balance);
            },
            child: Text(l10n.cashClose),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}

class _OpenCashSection extends StatefulWidget {
  const _OpenCashSection({required this.onOpen});

  final Future<void> Function(double balance) onOpen;

  @override
  State<_OpenCashSection> createState() => _OpenCashSectionState();
}

class _OpenCashSectionState extends State<_OpenCashSection> {
  final _controller = TextEditingController(text: '0');
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Row(
      children: [
        SizedBox(
          width: 240,
          child: AppTextField(
            controller: _controller,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: l10n.cashOpeningBalance),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton(
          onPressed: _loading
              ? null
              : () async {
                  setState(() => _loading = true);
                  final balance = double.tryParse(_controller.text) ?? 0;
                  await widget.onOpen(balance);
                  if (mounted) setState(() => _loading = false);
                },
          child: _loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.cashOpen),
        ),
      ],
    );
  }
}

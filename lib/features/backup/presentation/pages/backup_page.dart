import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/backup/services/backup_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BackupPage extends ConsumerStatefulWidget {
  const BackupPage({super.key});

  @override
  ConsumerState<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends ConsumerState<BackupPage> {
  final _service = BackupService();
  bool _loading = false;
  String? _message;
  bool _isError = false;

  Future<void> _export() async {
    final l10n = AppLocalizations.of(context)!;

    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: l10n.backupExportDialogTitle,
        fileName:
            'electradesk_backup_${DateTime.now().millisecondsSinceEpoch}.db',
        type: FileType.custom,
        allowedExtensions: ['db'],
      );

      if (path == null || path.isEmpty) {
        if (mounted) setState(() => _loading = false);
        return;
      }

      await _service.exportTo(path);
      if (!mounted) return;

      setState(() {
        _loading = false;
        _message = l10n.backupExportSuccess(path);
        _isError = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = '${l10n.error}: $e';
        _isError = true;
      });
    }
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context)!;

    final result = await FilePicker.platform.pickFiles(
      dialogTitle: l10n.backupImportDialogTitle,
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    if (result == null || result.files.single.path == null) return;

    if (!mounted) return;
    final path = result.files.single.path!;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.backupRestore),
        content: Text(l10n.backupRestoreWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: Text(l10n.backupRestore),
          ),
        ],
      ),
    );

    if (ok != true || !mounted) return;

    setState(() {
      _loading = true;
      _message = null;
    });

    try {
      final db = getIt<AppDatabase>();
      await db.close();
      getIt.unregister<AppDatabase>();

      await _service.restoreFrom(path);

      final dbPath = await _service.getDbPath();
      final newDb = AppDatabase(path: dbPath);
      getIt.registerSingleton<AppDatabase>(newDb, dispose: (d) => d.close());

      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = l10n.backupRestoreDone;
        _isError = false;
      });
    } catch (e) {
      await initDependencies();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _message = '${l10n.error}: $e';
        _isError = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return AppScaffold(
      title: l10n.backup,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageSectionCard(
              child: PageHeader(
                title: l10n.backup,
                subtitle: l10n.backupExportDescription,
              ),
            ),
            const SizedBox(height: 8),
            if (_message != null)
              PageSectionCard(
                child: Row(
                  children: [
                    Icon(
                      _isError
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline,
                      color: _isError ? colorScheme.error : colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _message!,
                        style: TextStyle(
                          color: _isError
                              ? colorScheme.error
                              : colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_message != null) const SizedBox(height: 8),
            PageSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PageHeader(
                    title: l10n.backupExportTitle,
                    subtitle: l10n.backupExportDescription,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _loading ? null : _export,
                    icon: const Icon(Icons.save_alt_rounded),
                    label: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.backupExport),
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
                    title: l10n.backupRestoreTitle,
                    subtitle: l10n.backupRestoreDescription,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.tonalIcon(
                    onPressed: _loading ? null : _import,
                    icon: const Icon(Icons.restore),
                    label: Text(l10n.backupRestore),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

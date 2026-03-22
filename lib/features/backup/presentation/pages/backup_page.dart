import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/backup/services/backup_service.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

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
    setState(() {
      _loading = true;
      _message = null;
    });
    try {
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Exporter la sauvegarde',
        fileName: 'electradesk_backup_${DateTime.now().millisecondsSinceEpoch}.db',
        type: FileType.custom,
        allowedExtensions: ['db'],
      );
      if (path == null || path.isEmpty) {
        setState(() => _loading = false);
        return;
      }
      await _service.exportTo(path);
      if (mounted) {
        setState(() {
          _loading = false;
          _message = 'Sauvegarde exportée vers $path';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _message = 'Erreur: $e';
          _isError = true;
        });
      }
    }
  }

  Future<void> _import() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Choisir le fichier de restauration',
      type: FileType.custom,
      allowedExtensions: ['db'],
    );
    if (result == null || result.files.single.path == null) return;
    if (!mounted) return;
    final path = result.files.single.path!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restaurer'),
        content: const Text(
          'Cela remplacera toutes les données actuelles. Voulez-vous continuer ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Restaurer'),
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
      if (mounted) {
        setState(() {
          _loading = false;
          _message = 'Restauration terminée. Redémarrez l\'application.';
          _isError = false;
        });
      }
    } catch (e) {
      await initDependencies();
      if (mounted) {
        setState(() {
          _loading = false;
          _message = 'Erreur: $e';
          _isError = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Sauvegarde / Restauration',
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_message != null)
              Card(
                color: _isError ? Colors.red.shade50 : Colors.green.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_message!),
                ),
              ),
            if (_message != null) const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sauvegarder les données',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Exportez une copie de la base de données vers un fichier.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _loading ? null : _export,
                      child: _loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.save),
                                SizedBox(width: 8),
                                Text('Exporter'),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Restaurer les données',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Remplace toutes les données par une sauvegarde précédente.',
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonal(
                      onPressed: _loading ? null : _import,
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.orange.shade100,
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.restore),
                          SizedBox(width: 8),
                          Text('Restaurer depuis fichier'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

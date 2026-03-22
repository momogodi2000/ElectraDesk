import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:electradesk/core/config/env_config.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/drive_backup_service.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';
import 'package:electradesk/features/reports/services/report_delivery_service.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';

class ReportConfigPage extends ConsumerStatefulWidget {
  const ReportConfigPage({super.key});

  @override
  ConsumerState<ReportConfigPage> createState() => _ReportConfigPageState();
}

class _ReportConfigPageState extends ConsumerState<ReportConfigPage> {
  final _formKey = GlobalKey<FormState>();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: '587');
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _recipientController = TextEditingController();
  bool _useTls = true;
  bool _sendEmail = true;
  bool _backupDrive = false;
  final _scheduleTimeController = TextEditingController(text: '08:00');
  bool _scheduleEnabled = false;
  bool _loading = false;
  String? _message;

  final _driveService = DriveBackupService();
  final _reportService = ReportDeliveryService();

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    final hasStored = settings.any((s) => s.key == 'smtp_host');
    if (!hasStored) {
      _hostController.text = EnvConfig.smtpHost;
      _portController.text = EnvConfig.smtpPort.toString();
      _useTls = EnvConfig.smtpUseTls;
    }
    for (final s in settings) {
      switch (s.key) {
        case 'smtp_host':
          _hostController.text = s.value;
          break;
        case 'smtp_port':
          _portController.text = s.value;
          break;
        case 'smtp_username':
          _usernameController.text = s.value;
          break;
        case 'smtp_password':
          _passwordController.text = s.value;
          break;
        case 'smtp_recipient':
          _recipientController.text = s.value;
          break;
        case 'smtp_use_tls':
          _useTls = s.value == '1';
          break;
        case 'report_send_email':
          _sendEmail = s.value == '1';
          break;
        case 'report_backup_drive':
          _backupDrive = s.value == '1';
          break;
        case 'report_schedule_enabled':
          _scheduleEnabled = s.value == '1';
          break;
        case 'report_schedule_time':
          _scheduleTimeController.text = s.value.isEmpty ? '08:00' : s.value;
          break;
      }
    }
    setState(() {});
  }

  Future<void> _saveSettings() async {
    final db = getIt<AppDatabase>();
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_host',
            value: _hostController.text,
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_port',
            value: _portController.text,
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_username',
            value: _usernameController.text,
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_password',
            value: _passwordController.text,
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_recipient',
            value: _recipientController.text,
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'smtp_use_tls',
            value: _useTls ? '1' : '0',
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'report_send_email',
            value: _sendEmail ? '1' : '0',
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'report_backup_drive',
            value: _backupDrive ? '1' : '0',
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'report_schedule_enabled',
            value: _scheduleEnabled ? '1' : '0',
          ),
        );
    await db.into(db.settings).insertOnConflictUpdate(
          SettingsCompanion.insert(
            key: 'report_schedule_time',
            value: _scheduleTimeController.text.trim().isEmpty
                ? '08:00'
                : _scheduleTimeController.text.trim(),
          ),
        );
  }

  SmtpConfig _getSmtpConfig() => SmtpConfig(
        host: _hostController.text.trim(),
        port: int.tryParse(_portController.text) ?? 587,
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        useTls: _useTls,
        recipientEmail: _recipientController.text.trim(),
      );

  @override
  void dispose() {
    _hostController.dispose();
    _portController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _recipientController.dispose();
    _scheduleTimeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Rapport quotidien',
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Card(
                    color: _message!.startsWith('Erreur')
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(_message!),
                    ),
                  ),
                ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Email (SMTP) - Optionnel',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Activez uniquement si vous souhaitez recevoir les rapports par email. La configuration SMTP est facultative.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text('Activer l\'envoi par email'),
                        subtitle: Text(_sendEmail ? 'Configuré' : 'Désactivé'),
                        value: _sendEmail,
                        onChanged: (v) => setState(() => _sendEmail = v),
                      ),
                      TextFormField(
                        controller: _hostController,
                        decoration: const InputDecoration(
                          labelText: 'Serveur SMTP (ex: smtp.gmail.com)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _portController,
                        decoration: const InputDecoration(labelText: 'Port'),
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _usernameController,
                        decoration: const InputDecoration(labelText: 'Utilisateur'),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Mot de passe (ou mot de passe d\'application)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        controller: _recipientController,
                        decoration: const InputDecoration(
                          labelText: 'Destinataire (vide = utilisateur SMTP)',
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('TLS'),
                        value: _useTls,
                        onChanged: (v) => setState(() => _useTls = v),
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
                      Text(
                        'Google Drive',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text('Sauvegarder sur Google Drive'),
                        value: _backupDrive,
                        onChanged: (v) => setState(() => _backupDrive = v),
                      ),
                      FutureBuilder<bool>(
                        future: _driveService.isSignedIn,
                        builder: (context, snap) {
                          final signedIn = snap.data ?? false;
                          return FilledButton(
                            onPressed: () async {
                              if (signedIn) {
                                await _driveService.signOut();
                                setState(() {});
                              } else {
                                final r = await _driveService.signIn();
                                setState(() {
                                  _message = r.success
                                      ? 'Connecté à Google'
                                      : 'Erreur: ${r.error}';
                                });
                              }
                            },
                            child: Text(signedIn ? 'Déconnecter Google' : 'Connecter Google'),
                          );
                        },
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
                      Text(
                        'Rapport planifié',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Générer le rapport automatiquement à une heure fixe chaque jour.',
                      ),
                      const SizedBox(height: 16),
                      SwitchListTile(
                        title: const Text('Activer le rapport planifié'),
                        value: _scheduleEnabled,
                        onChanged: (v) => setState(() => _scheduleEnabled = v),
                      ),
                      TextFormField(
                        controller: _scheduleTimeController,
                        decoration: const InputDecoration(
                          labelText: 'Heure (HH:mm)',
                          hintText: '08:00',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  FilledButton(
                    onPressed: _loading
                        ? null
                        : () async {
                            await _saveSettings();
                            setState(() => _message = 'Paramètres enregistrés');
                          },
                    child: const Text('Enregistrer'),
                  ),
                  const SizedBox(width: 16),
                  FilledButton.tonal(
                    onPressed: _loading
                        ? null
                        : () async {
                            setState(() {
                              _loading = true;
                              _message = null;
                            });
                            await _saveSettings();
                            final result = await _reportService.deliverReport(
                              date: DateTime.now(),
                              smtpConfig: _getSmtpConfig(),
                              sendEmail: _sendEmail,
                              backupToDrive: _backupDrive,
                            );
                            setState(() {
                              _loading = false;
                              _message = result.success
                                  ? 'Rapport envoyé (Email: ${result.emailSent}, Drive: ${result.driveBackedUp})'
                                  : 'Erreur: ${result.error}';
                            });
                          },
                    child: _loading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Test (rapport aujourd\'hui)'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

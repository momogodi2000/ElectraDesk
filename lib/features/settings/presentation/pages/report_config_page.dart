import 'package:electradesk/core/config/env_config.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/reports/services/drive_backup_service.dart';
import 'package:electradesk/features/reports/services/email_report_service.dart';
import 'package:electradesk/features/reports/services/report_delivery_service.dart';
import 'package:electradesk/l10n/app_localizations.dart';
import 'package:electradesk/shared/widgets/app_scaffold.dart';
import 'package:electradesk/shared/widgets/page_components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  final _scheduleTimeController = TextEditingController(text: '08:00');

  bool _useTls = true;
  bool _sendEmail = true;
  bool _backupDrive = false;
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

    if (mounted) setState(() {});
  }

  Future<void> _saveSettings() async {
    final db = getIt<AppDatabase>();

    Future<void> saveValue(String key, String value) async {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: value),
          );
    }

    await saveValue('smtp_host', _hostController.text.trim());
    await saveValue('smtp_port', _portController.text.trim());
    await saveValue('smtp_username', _usernameController.text.trim());
    await saveValue('smtp_password', _passwordController.text);
    await saveValue('smtp_recipient', _recipientController.text.trim());
    await saveValue('smtp_use_tls', _useTls ? '1' : '0');
    await saveValue('report_send_email', _sendEmail ? '1' : '0');
    await saveValue('report_backup_drive', _backupDrive ? '1' : '0');
    await saveValue('report_schedule_enabled', _scheduleEnabled ? '1' : '0');
    await saveValue(
      'report_schedule_time',
      _scheduleTimeController.text.trim().isEmpty
          ? '08:00'
          : _scheduleTimeController.text.trim(),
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AppScaffold(
      title: l10n.dailyReport,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageSectionCard(
                child: PageHeader(
                  title: l10n.dailyReport,
                  subtitle: l10n.dailyReportSubtitle,
                ),
              ),
              const SizedBox(height: 8),
              if (_message != null) ...[
                PageSectionCard(
                  child: Text(
                    _message!,
                    style: TextStyle(
                      color: _message!.startsWith('${l10n.error}:')
                          ? Colors.red
                          : Colors.green,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              PageSectionCard(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: _loading
                          ? null
                          : () async {
                              await _saveSettings();
                              if (mounted) {
                                setState(
                                  () => _message = l10n.reportSettingsSaved,
                                );
                              }
                            },
                      icon: const Icon(Icons.save_rounded),
                      label: Text(l10n.save),
                    ),
                    FilledButton.tonalIcon(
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

                              if (!mounted) return;
                              setState(() {
                                _loading = false;
                                _message = result.success
                                    ? l10n.reportTestSuccess(
                                        result.emailSent,
                                        result.driveBackedUp,
                                      )
                                    : '${l10n.error}: ${result.error}';
                              });
                            },
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_arrow_rounded),
                      label: Text(l10n.reportRunTest),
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
                      title: l10n.reportEmailTitle,
                      subtitle: l10n.reportEmailSubtitle,
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: Text(l10n.reportEnableEmail),
                      value: _sendEmail,
                      onChanged: (v) => setState(() => _sendEmail = v),
                    ),
                    TextFormField(
                      controller: _hostController,
                      decoration: InputDecoration(
                        labelText: l10n.reportSmtpHost,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _portController,
                      decoration: InputDecoration(
                        labelText: l10n.reportSmtpPort,
                      ),
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _usernameController,
                      decoration: InputDecoration(
                        labelText: l10n.reportSmtpUser,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: InputDecoration(labelText: l10n.password),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _recipientController,
                      decoration: InputDecoration(
                        labelText: l10n.reportRecipient,
                      ),
                    ),
                    SwitchListTile(
                      title: Text(l10n.reportTls),
                      value: _useTls,
                      onChanged: (v) => setState(() => _useTls = v),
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
                      title: l10n.reportDriveTitle,
                      subtitle: l10n.reportDriveSubtitle,
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: Text(l10n.reportEnableDrive),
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
                              if (mounted) setState(() {});
                            } else {
                              final r = await _driveService.signIn();
                              if (mounted) {
                                setState(() {
                                  _message = r.success
                                      ? l10n.reportGoogleConnected
                                      : '${l10n.error}: ${r.error}';
                                });
                              }
                            }
                          },
                          child: Text(
                            signedIn
                                ? l10n.reportGoogleDisconnect
                                : l10n.reportGoogleConnect,
                          ),
                        );
                      },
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
                      title: l10n.reportScheduleTitle,
                      subtitle: l10n.reportScheduleSubtitle,
                    ),
                    const SizedBox(height: 10),
                    SwitchListTile(
                      title: Text(l10n.reportScheduleEnable),
                      value: _scheduleEnabled,
                      onChanged: (v) => setState(() => _scheduleEnabled = v),
                    ),
                    TextFormField(
                      controller: _scheduleTimeController,
                      decoration: InputDecoration(
                        labelText: l10n.reportScheduleTime,
                        hintText: '08:00',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

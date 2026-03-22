import 'dart:io';

import 'package:mailer/mailer.dart';
import 'package:mailer/smtp_server.dart';

/// Configuration for SMTP email
class SmtpConfig {
  const SmtpConfig({
    required this.host,
    required this.port,
    required this.username,
    required this.password,
    this.useTls = true,
    this.recipientEmail = '',
  });

  final String host;
  final int port;
  final String username;
  final String password;
  final bool useTls;
  final String recipientEmail;

  bool get isConfigured =>
      host.isNotEmpty && username.isNotEmpty && password.isNotEmpty;
}

/// Service to send daily report PDF via email
class EmailReportService {
  Future<EmailResult> sendReport({
    required File pdfFile,
    required DateTime reportDate,
    required SmtpConfig config,
  }) async {
    if (!config.isConfigured) {
      return EmailResult(success: false, error: 'Configuration SMTP incomplète');
    }

    try {
      final smtpServer = config.useTls
          ? SmtpServer(config.host, port: config.port, username: config.username, password: config.password)
          : SmtpServer(config.host, port: config.port, allowInsecure: true, username: config.username, password: config.password);

      final recipient = config.recipientEmail.isNotEmpty
          ? config.recipientEmail
          : config.username;

      final message = Message()
        ..from = Address(config.username, 'ElectraDesk')
        ..recipients.add(recipient)
        ..subject = 'Rapport quotidien ElectraDesk - ${reportDate.day}/${reportDate.month}/${reportDate.year}'
        ..text = 'Veuillez trouver ci-joint le rapport quotidien.'
        ..attachments = [
          FileAttachment(
            pdfFile,
            fileName: 'rapport_${reportDate.year}${reportDate.month.toString().padLeft(2, '0')}${reportDate.day.toString().padLeft(2, '0')}.pdf',
          ),
        ];

      await send(message, smtpServer);
      return EmailResult(success: true);
    } catch (e, st) {
      return EmailResult(success: false, error: e.toString(), stackTrace: st);
    }
  }
}

class EmailResult {
  EmailResult({required this.success, this.error, this.stackTrace});
  final bool success;
  final String? error;
  final StackTrace? stackTrace;
}

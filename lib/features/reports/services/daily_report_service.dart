import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/core/database/app_database.dart';

/// Service for generating daily PDF reports
class DailyReportService {
  /// Optional directory for report output (used in tests)
  Directory? outputDirectory;

  Future<File> generateReport(DateTime date) async {
    final db = getIt<AppDatabase>();

    final startOfDay = DateTime(date.year, date.month, date.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final allSales = await db.select(db.sales).get();
    final sales = allSales.where((s) {
      final d = s.createdAt;
      return d.isAfter(startOfDay.subtract(const Duration(seconds: 1))) &&
          d.isBefore(endOfDay);
    }).toList();

    final totalSales = sales.fold<double>(0, (sum, s) => sum + s.totalTtc);

    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              'Rapport quotidien ElectraDesk',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 16),
            pw.Text('Date: ${date.day}/${date.month}/${date.year}'),
            pw.SizedBox(height: 24),
            pw.Text(
              'Résumé des ventes',
              style: pw.TextStyle(
                fontSize: 18,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text('Nombre de ventes: ${sales.length}'),
            pw.Text('Chiffre d\'affaires: $totalSales FCFA'),
          ],
        ),
      ),
    );

    final dir = outputDirectory ?? await AppDataPathService.getAppDataDirectory();
    final path = '${dir.path}/rapport_${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}.pdf';
    final file = File(path);
    await file.writeAsBytes(await pdf.save());
    return file;
  }
}

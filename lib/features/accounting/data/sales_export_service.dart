import 'dart:io';

import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:electradesk/core/config/app_data_path_service.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/accounting/data/accounting_repository.dart';

/// Exports sales data to Excel
class SalesExportService {
  final _db = getIt<AppDatabase>();
  final _repo = AccountingRepository();

  Future<String?> exportToExcel(DateTime start, DateTime end) async {
    final bytes = await _generateExcelBytes(start, end);
    if (bytes == null || bytes.isEmpty) return null;

    final dir = await AppDataPathService.getAppDataDirectory();
    final fileName =
        'Ventes_${start.year}${start.month.toString().padLeft(2, '0')}${start.day.toString().padLeft(2, '0')}_${end.year}${end.month.toString().padLeft(2, '0')}${end.day.toString().padLeft(2, '0')}.xlsx';
    final path = '${dir.path}/$fileName';
    await File(path).writeAsBytes(bytes);
    return path;
  }

  /// Prompts user to choose save location and exports
  Future<String?> exportWithPicker(DateTime start, DateTime end) async {
    final bytes = await _generateExcelBytes(start, end);
    if (bytes == null || bytes.isEmpty) return null;

    final fileName =
        'Ventes_${start.year}${start.month.toString().padLeft(2, '0')}${start.day.toString().padLeft(2, '0')}_${end.year}${end.month.toString().padLeft(2, '0')}${end.day.toString().padLeft(2, '0')}.xlsx';
    final result = await FilePicker.platform.saveFile(
      dialogTitle: 'Exporter les ventes en Excel',
      fileName: fileName,
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );
    if (result != null && result.isNotEmpty) {
      await File(result).writeAsBytes(bytes);
      return result;
    }
    return null;
  }

  Future<List<int>?> _generateExcelBytes(DateTime start, DateTime end) async {
    final sales = await _repo.getSalesInRange(start, end);
    if (sales.isEmpty) return null;

    // Preload clients map to avoid N+1 queries
    final clientIds = sales
        .where((s) => s.clientId != null)
        .map((s) => s.clientId!)
        .toSet();
    final clientMap = <int, String>{};
    if (clientIds.isNotEmpty) {
      final clients = await (_db.select(_db.clients)
            ..where((c) => c.id.isIn(clientIds)))
          .get();
      for (final c in clients) {
        clientMap[c.id] = c.name;
      }
    }

    final excel = Excel.createExcel();
    final sheetName = excel.getDefaultSheet() ?? 'Ventes';

    excel.appendRow(sheetName, [
      TextCellValue('Date'),
      TextCellValue('N° Facture'),
      TextCellValue('Client'),
      TextCellValue('Mode paiement'),
      TextCellValue('Total HT'),
      TextCellValue('TVA'),
      TextCellValue('Total TTC'),
      TextCellValue('Statut'),
    ]);

    for (final sale in sales) {
      final clientName = sale.clientId != null
          ? (clientMap[sale.clientId] ?? '')
          : '';

      excel.appendRow(sheetName, [
        DateTimeCellValue.fromDateTime(sale.createdAt),
        TextCellValue(sale.invoiceNumber),
        TextCellValue(clientName),
        TextCellValue(sale.paymentMode),
        DoubleCellValue(sale.totalHt),
        DoubleCellValue(sale.tvaAmount),
        DoubleCellValue(sale.totalTtc),
        TextCellValue(sale.status),
      ]);
    }

    return excel.encode();
  }
}

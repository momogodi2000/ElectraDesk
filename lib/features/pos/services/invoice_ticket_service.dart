import 'dart:io';
import 'dart:typed_data';

import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

enum TicketPrintFormat { thermal, a4 }

/// Generates and prints invoice tickets in thermal and A4 formats.
class InvoiceTicketService {
  static pw.ThemeData? _cachedUnicodeTheme;

  Future<BusinessProfile?> _getBusinessProfile() async {
    final db = getIt<AppDatabase>();
    return (db.select(db.businessProfiles)..where((b) => b.id.equals(1)))
        .getSingleOrNull();
  }

  Future<String?> _getSetting(String key) async {
    final db = getIt<AppDatabase>();
    final settings = await db.select(db.settings).get();
    for (final s in settings) {
      if (s.key == key) return s.value;
    }
    return null;
  }

  Future<String?> _getShopLogoPath() => _getSetting('shop_logo_path');
  Future<String> _getShopName() async =>
      (await _getSetting('shop_name')) ?? AppConstants.appName;
  Future<String> _getShopAddress() async =>
      (await _getSetting('shop_address')) ?? '';
  Future<String> _getShopPhone() async =>
      (await _getSetting('shop_phone')) ?? '';
  Future<String> _getShopEmail() async =>
      (await _getSetting('shop_email')) ?? '';
  Future<String> _getShopNiu() async =>
      (await _getSetting('shop_niu')) ?? '';

  String _paymentModeLabel(String mode) {
    switch (mode) {
      case 'especes':
        return 'Especes';
      case 'mtn_momo':
        return 'MTN Mobile Money';
      case 'orange_money':
        return 'Orange Money';
      case 'virement':
        return 'Virement bancaire';
      case 'credit':
        return 'Credit';
      default:
        return mode;
    }
  }

  Future<pw.ThemeData?> _unicodeThemeIfConfigured() async {
    if (_cachedUnicodeTheme != null) return _cachedUnicodeTheme;

    // Optional: configure external fonts paths in settings.
    // This avoids bundling .ttf in the repo while still supporting Unicode
    // on tickets (accents, symbols, etc.).
    final regularPath = (await _getSetting('pdf_font_regular_path'))?.trim();
    final boldPath = (await _getSetting('pdf_font_bold_path'))?.trim();

    if (regularPath == null || regularPath.isEmpty) return null;
    try {
      final regularFile = File(regularPath);
      if (!await regularFile.exists()) return null;
      final regularBytes = await regularFile.readAsBytes();
      final regular = pw.Font.ttf(regularBytes.buffer.asByteData());

      pw.Font? bold;
      if (boldPath != null && boldPath.isNotEmpty) {
        final boldFile = File(boldPath);
        if (await boldFile.exists()) {
          final boldBytes = await boldFile.readAsBytes();
          bold = pw.Font.ttf(boldBytes.buffer.asByteData());
        }
      }

      _cachedUnicodeTheme = pw.ThemeData.withFont(
        base: regular,
        bold: bold ?? regular,
      );
      return _cachedUnicodeTheme;
    } catch (_) {
      return null;
    }
  }

  Future<pw.Document> buildInvoicePdf({
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    String? paymentDetails,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
    TicketPrintFormat format = TicketPrintFormat.thermal,
  }) async {
    final bp = await _getBusinessProfile();

    final shopName = bp?.shopName ?? await _getShopName();
    final shopAddress = bp?.address ?? await _getShopAddress();
    final shopPhone = bp?.phone ?? await _getShopPhone();
    final shopEmail = bp?.email ?? await _getShopEmail();
    final shopNiu = bp?.taxNumber ?? await _getShopNiu();

    final shopCountry = bp?.country ?? 'CM';
    final shopRccm = bp?.businessRegistrationNumber;
    final shopVat = bp?.vatNumber;
    final logoPath = await _getShopLogoPath();

    pw.ImageProvider? logoImage;
    if (logoPath != null && logoPath.isNotEmpty) {
      final f = File(logoPath);
      if (await f.exists()) {
        try {
          logoImage = pw.MemoryImage(await f.readAsBytes());
        } catch (_) {
          logoImage = null;
        }
      }
    }

    final qrData = '$invoiceNumber|$totalTtc|${createdAt.toIso8601String()}|$shopName';

    final theme = await _unicodeThemeIfConfigured();
    final pdf = pw.Document(theme: theme);

    if (format == TicketPrintFormat.thermal) {
      _buildThermalPage(
        pdf: pdf,
        logoImage: logoImage,
        shopName: shopName,
        shopAddress: shopAddress,
        shopPhone: shopPhone,
        shopEmail: shopEmail,
        shopNiu: shopNiu,
        shopCountry: shopCountry,
        shopRccm: shopRccm,
        shopVat: shopVat,
        invoiceNumber: invoiceNumber,
        totalTtc: totalTtc,
        totalHt: totalHt,
        tvaAmount: tvaAmount,
        paymentMode: paymentDetails?.trim().isNotEmpty == true ? paymentDetails! : paymentMode,
        userName: userName,
        items: items,
        createdAt: createdAt,
        qrData: qrData,
      );
    } else {
      _buildA4Page(
        pdf: pdf,
        logoImage: logoImage,
        shopName: shopName,
        shopAddress: shopAddress,
        shopPhone: shopPhone,
        shopEmail: shopEmail,
        shopNiu: shopNiu,
        shopCountry: shopCountry,
        shopRccm: shopRccm,
        shopVat: shopVat,
        invoiceNumber: invoiceNumber,
        totalTtc: totalTtc,
        totalHt: totalHt,
        tvaAmount: tvaAmount,
        paymentMode: paymentDetails?.trim().isNotEmpty == true ? paymentDetails! : paymentMode,
        userName: userName,
        items: items,
        createdAt: createdAt,
        qrData: qrData,
      );
    }

    return pdf;
  }

  void _buildThermalPage({
    required pw.Document pdf,
    required pw.ImageProvider? logoImage,
    required String shopName,
    required String shopAddress,
    required String shopPhone,
    required String shopEmail,
    required String shopNiu,
    required String shopCountry,
    required String? shopRccm,
    required String? shopVat,
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
    required String qrData,
  }) {
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80,
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (logoImage != null)
              pw.Center(
                child: pw.Container(
                  height: 50,
                  width: 80,
                  alignment: pw.Alignment.center,
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                ),
              )
            else
              pw.SizedBox(height: 8),
            pw.Text(
              shopName,
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
              textAlign: pw.TextAlign.center,
            ),
            if (shopAddress.isNotEmpty)
              pw.Text(shopAddress, style: const pw.TextStyle(fontSize: 9)),
            if (shopPhone.isNotEmpty)
              pw.Text(shopPhone, style: const pw.TextStyle(fontSize: 9)),
            if (shopEmail.isNotEmpty)
              pw.Text(shopEmail, style: const pw.TextStyle(fontSize: 9)),
            if (shopNiu.isNotEmpty)
              pw.Text('NIU/NIF: $shopNiu', style: const pw.TextStyle(fontSize: 8)),
            pw.Text('Pays: $shopCountry', style: const pw.TextStyle(fontSize: 8)),
            if (shopRccm != null && shopRccm.trim().isNotEmpty)
              pw.Text('RCCM: ${shopRccm.trim()}', style: const pw.TextStyle(fontSize: 8)),
            if (shopVat != null && shopVat.trim().isNotEmpty)
              pw.Text('TVA: ${shopVat.trim()}', style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 1),
            pw.Text('FACTURE', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.Text(invoiceNumber, style: const pw.TextStyle(fontSize: 12)),
            pw.Text(
              'Date: ${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.Text('Emis par: $userName', style: const pw.TextStyle(fontSize: 9)),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 1),
            pw.Text('DETAIL DE LA COMMANDE', style: const pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 4),
            ...items.map(
              (item) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        '${item.designation} (${item.ref})',
                        style: const pw.TextStyle(fontSize: 9),
                        maxLines: 2,
                      ),
                    ),
                    pw.Text(
                      '${item.qty} x ${CurrencyFormatter.formatXaf(item.unitPrice)}',
                      style: const pw.TextStyle(fontSize: 8),
                    ),
                    pw.Text(
                      CurrencyFormatter.formatXaf(item.total),
                      style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
            pw.Divider(thickness: 1),
            _totalsSection(totalHt, tvaAmount, totalTtc),
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.all(4),
              color: PdfColors.green100,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text('STATUS: PAYE', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
            pw.Text('Mode: ${_paymentModeLabel(paymentMode)}', style: const pw.TextStyle(fontSize: 8)),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrData,
                width: 60,
                height: 60,
                drawText: false,
              ),
            ),
            pw.SizedBox(height: 4),
            pw.Text('Merci pour votre achat', style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic)),
          ],
        ),
      ),
    );
  }

  void _buildA4Page({
    required pw.Document pdf,
    required pw.ImageProvider? logoImage,
    required String shopName,
    required String shopAddress,
    required String shopPhone,
    required String shopEmail,
    required String shopNiu,
    required String shopCountry,
    required String? shopRccm,
    required String? shopVat,
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
    required String qrData,
  }) {
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (logoImage != null)
                pw.Container(
                  width: 80,
                  height: 60,
                  alignment: pw.Alignment.center,
                  child: pw.Image(logoImage, fit: pw.BoxFit.contain),
                )
              else
                pw.SizedBox(width: 80),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(shopName, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold)),
                    if (shopAddress.isNotEmpty) pw.Text(shopAddress, style: const pw.TextStyle(fontSize: 10)),
                    if (shopPhone.isNotEmpty) pw.Text(shopPhone, style: const pw.TextStyle(fontSize: 10)),
                    if (shopEmail.isNotEmpty) pw.Text(shopEmail, style: const pw.TextStyle(fontSize: 10)),
                    if (shopNiu.isNotEmpty) pw.Text('NIU/NIF: $shopNiu', style: const pw.TextStyle(fontSize: 9)),
                    pw.Text('Pays: $shopCountry', style: const pw.TextStyle(fontSize: 9)),
                    if (shopRccm != null && shopRccm.trim().isNotEmpty)
                      pw.Text('RCCM: ${shopRccm.trim()}', style: const pw.TextStyle(fontSize: 9)),
                    if (shopVat != null && shopVat.trim().isNotEmpty)
                      pw.Text('TVA: ${shopVat.trim()}', style: const pw.TextStyle(fontSize: 9)),
                  ],
                ),
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text('FACTURE', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                  pw.Text(invoiceNumber, style: const pw.TextStyle(fontSize: 11)),
                  pw.Text(
                    '${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.Text('Emis par: $userName', style: const pw.TextStyle(fontSize: 10)),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey400, width: 0.6),
            columnWidths: {
              0: const pw.FlexColumnWidth(4),
              1: const pw.FlexColumnWidth(1.2),
              2: const pw.FlexColumnWidth(2),
              3: const pw.FlexColumnWidth(2),
            },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _cell('Produit', bold: true),
                  _cell('Qte', bold: true),
                  _cell('PU', bold: true),
                  _cell('Total', bold: true),
                ],
              ),
              ...items.map(
                (item) => pw.TableRow(
                  children: [
                    _cell('${item.designation} (${item.ref})'),
                    _cell('${item.qty}'),
                    _cell(CurrencyFormatter.formatXaf(item.unitPrice)),
                    _cell(CurrencyFormatter.formatXaf(item.total), alignRight: true),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Container(
              width: 220,
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey400, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: _totalsSection(totalHt, tvaAmount, totalTtc),
            ),
          ),
          pw.SizedBox(height: 14),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Text(
                  'Mode de paiement: ${_paymentModeLabel(paymentMode)}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ),
              pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrData,
                width: 70,
                height: 70,
                drawText: false,
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Text('Merci pour votre confiance.', style: pw.TextStyle(fontSize: 10, fontStyle: pw.FontStyle.italic)),
        ],
      ),
    );
  }

  pw.Widget _cell(String text, {bool bold = false, bool alignRight = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Align(
        alignment: alignRight ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
        child: pw.Text(
          text,
          style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
        ),
      ),
    );
  }

  pw.Widget _totalsSection(double totalHt, double tvaAmount, double totalTtc) {
    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('HT:', style: const pw.TextStyle(fontSize: 10)),
            pw.Text(CurrencyFormatter.formatXaf(totalHt), style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('TVA 19.25%:', style: const pw.TextStyle(fontSize: 10)),
            pw.Text(CurrencyFormatter.formatXaf(tvaAmount), style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
        pw.Divider(),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('TTC:', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
            pw.Text(CurrencyFormatter.formatXaf(totalTtc), style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Future<Uint8List> buildInvoicePdfBytes({
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    String? paymentDetails,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
    TicketPrintFormat format = TicketPrintFormat.thermal,
  }) async {
    final pdf = await buildInvoicePdf(
      invoiceNumber: invoiceNumber,
      totalTtc: totalTtc,
      totalHt: totalHt,
      tvaAmount: tvaAmount,
      paymentMode: paymentMode,
      paymentDetails: paymentDetails,
      userName: userName,
      items: items,
      createdAt: createdAt,
      format: format,
    );
    return Uint8List.fromList(await pdf.save());
  }

  Future<void> printInvoice({
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    String? paymentDetails,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
    TicketPrintFormat format = TicketPrintFormat.thermal,
    String? preferredPrinterName,
  }) async {
    final bytes = await buildInvoicePdfBytes(
      invoiceNumber: invoiceNumber,
      totalTtc: totalTtc,
      totalHt: totalHt,
      tvaAmount: tvaAmount,
      paymentMode: paymentMode,
      paymentDetails: paymentDetails,
      userName: userName,
      items: items,
      createdAt: createdAt,
      format: format,
    );

    final candidates = await Printing.listPrinters();
    final selected = preferredPrinterName == null
        ? null
        : candidates.where((p) => p.name == preferredPrinterName).cast<Printer?>().firstOrNull;

    if (selected != null) {
      await Printing.directPrintPdf(
        printer: selected,
        onLayout: (_) async => bytes,
        name: 'Facture_$invoiceNumber.pdf',
      );
      return;
    }

    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'Facture_$invoiceNumber.pdf',
    );
  }
}

extension _FirstOrNullExt<T> on Iterable<T> {
  T? get firstOrNull => isEmpty ? null : first;
}

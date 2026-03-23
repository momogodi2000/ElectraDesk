import 'dart:io';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:electradesk/core/constants/app_constants.dart';
import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/core/di/injection.dart';
import 'package:electradesk/features/pos/data/pos_service.dart';

/// Generates and prints professional invoice tickets
class InvoiceTicketService {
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
        return 'Espèces';
      case 'mtn_momo':
        return 'MTN Mobile Money';
      case 'orange_money':
        return 'Orange Money';
      case 'virement':
        return 'Virement bancaire';
      case 'credit':
        return 'Crédit';
      default:
        return mode;
    }
  }

  Future<pw.Document> buildInvoicePdf({
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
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
        } catch (_) {}
      }
    }

    final qrData =
        '$invoiceNumber|$totalTtc|${createdAt.toIso8601String()}|$shopName';

    final pdf = pw.Document();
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
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
              ),
              textAlign: pw.TextAlign.center,
            ),
            if (shopAddress.isNotEmpty)
              pw.Text(shopAddress, style: const pw.TextStyle(fontSize: 9)),
            if (shopPhone.isNotEmpty)
              pw.Text(shopPhone, style: const pw.TextStyle(fontSize: 9)),
            if (shopEmail.isNotEmpty)
              pw.Text(shopEmail, style: const pw.TextStyle(fontSize: 9)),
            if (shopNiu.isNotEmpty)
              pw.Text('NIU/NIF: $shopNiu',
                  style: const pw.TextStyle(fontSize: 8)),
            pw.Text(
              'Pays: $shopCountry',
              style: const pw.TextStyle(fontSize: 8),
            ),
            if (shopRccm != null && shopRccm.trim().isNotEmpty)
              pw.Text(
                'RCCM: ${shopRccm.trim()}',
                style: const pw.TextStyle(fontSize: 8),
              ),
            if (shopVat != null && shopVat.trim().isNotEmpty)
              pw.Text(
                'TVA: ${shopVat.trim()}',
                style: const pw.TextStyle(fontSize: 8),
              ),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 1),
            pw.Text(
              'FACTURE',
              style: pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              invoiceNumber,
              style: const pw.TextStyle(fontSize: 12),
            ),
            pw.Text(
              'Date: ${createdAt.day.toString().padLeft(2, '0')}/${createdAt.month.toString().padLeft(2, '0')}/${createdAt.year} ${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.Text(
              'Émis par: $userName',
              style: const pw.TextStyle(fontSize: 9),
            ),
            pw.SizedBox(height: 8),
            pw.Divider(thickness: 1),
            pw.Text('DÉTAIL DE LA COMMANDE', style: pw.TextStyle(fontSize: 10)),
            pw.SizedBox(height: 4),
            ...items.map((item) => pw.Padding(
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
                )),
            pw.Divider(thickness: 1),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('HT:', style: const pw.TextStyle(fontSize: 9)),
                pw.Text(CurrencyFormatter.formatXaf(totalHt), style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TVA 19.25%:', style: const pw.TextStyle(fontSize: 9)),
                pw.Text(CurrencyFormatter.formatXaf(tvaAmount), style: const pw.TextStyle(fontSize: 9)),
              ],
            ),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TTC:', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                pw.Text(CurrencyFormatter.formatXaf(totalTtc), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Container(
              padding: const pw.EdgeInsets.all(4),
              color: PdfColors.green100,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text('STATUS: PAYÉ', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
            pw.Text(
              'Mode: ${_paymentModeLabel(paymentMode)}',
              style: const pw.TextStyle(fontSize: 8),
            ),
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
            pw.Text(
              'Merci pour votre achat',
              style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
            ),
          ],
        ),
      ),
    );
    return pdf;
  }

  Future<void> printInvoice({
    required String invoiceNumber,
    required double totalTtc,
    required double totalHt,
    required double tvaAmount,
    required String paymentMode,
    required String userName,
    required List<PosCartItem> items,
    required DateTime createdAt,
  }) async {
    final pdf = await buildInvoicePdf(
      invoiceNumber: invoiceNumber,
      totalTtc: totalTtc,
      totalHt: totalHt,
      tvaAmount: tvaAmount,
      paymentMode: paymentMode,
      userName: userName,
      items: items,
      createdAt: createdAt,
    );
    await Printing.layoutPdf(
      onLayout: (_) async => pdf.save(),
      name: 'Facture_$invoiceNumber.pdf',
    );
  }
}

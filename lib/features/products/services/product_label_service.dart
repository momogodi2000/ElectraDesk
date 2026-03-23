import 'package:electradesk/core/currency/currency_formatter.dart';
import 'package:electradesk/core/database/app_database.dart';
import 'package:electradesk/features/products/data/repositories/product_repository.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class ProductLabelService {
  ProductLabelService({ProductRepository? repository})
      : _repository = repository ?? ProductRepository();

  final ProductRepository _repository;

  Future<pw.Document> buildLabelsPdf(List<Product> products) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(16),
        build: (context) => [
          pw.Wrap(
            spacing: 12,
            runSpacing: 12,
            children: products.map(_buildLabelCard).toList(),
          ),
        ],
      ),
    );

    return pdf;
  }

  Future<void> printLabels(List<Product> products) async {
    final pdf = await buildLabelsPdf(products);
    await Printing.layoutPdf(onLayout: (_) async => pdf.save());
  }

  Future<void> printCurrentPageLabels() async {
    final products = await _repository.getProductsPage(0, 50);
    if (products.isEmpty) return;
    await printLabels(products);
  }

  pw.Widget _buildLabelCard(Product p) {
    final code = (p.barcode ?? '').trim();
    final qrPayload = (p.qrCode ?? '').trim();

    return pw.Container(
      width: 170,
      height: 120,
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey700),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            p.designation,
            maxLines: 2,
            style: pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            CurrencyFormatter.formatXaf(p.salePriceTtc),
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.Spacer(),
          if (code.isNotEmpty)
            pw.BarcodeWidget(
              barcode: pw.Barcode.code128(),
              data: code,
              width: 150,
              height: 25,
            ),
          if (code.isNotEmpty) pw.Text(code, style: const pw.TextStyle(fontSize: 7)),
          if (qrPayload.isNotEmpty)
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.BarcodeWidget(
                barcode: pw.Barcode.qrCode(),
                data: qrPayload,
                width: 28,
                height: 28,
              ),
            ),
        ],
      ),
    );
  }
}

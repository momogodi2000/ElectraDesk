import 'package:electradesk/l10n/app_localizations.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class UserGuideService {
  const UserGuideService();

  Future<List<int>> buildUserGuidePdf(AppLocalizations l10n) async {
    final pdf = pw.Document();

    final sections = [
      (l10n.guideOverviewTitle, l10n.guideOverviewBody),
      (l10n.guideSetupTitle, l10n.guideSetupBody),
      (l10n.guideAuthTitle, l10n.guideAuthBody),
      (l10n.guidePosTitle, l10n.guidePosBody),
      (l10n.guideLanTitle, l10n.guideLanBody),
      (l10n.guideBackupTitle, l10n.guideBackupBody),
    ];

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          pw.Text(
            l10n.userGuideTitle,
            style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            l10n.userGuideSubtitle,
            style: const pw.TextStyle(fontSize: 11),
          ),
          pw.SizedBox(height: 14),
          ...sections.map(
            (section) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 14),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    section.$1,
                    style: pw.TextStyle(
                      fontSize: 14,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(section.$2, style: const pw.TextStyle(fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
  }
}

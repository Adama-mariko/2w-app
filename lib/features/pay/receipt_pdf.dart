import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/utils/amount_format.dart';
import '../../core/utils/date_format.dart';
import 'models/payment_receipt.dart';

/// Le reçu d'un paiement en PDF (une page A6), à enregistrer ou partager.
/// Le PDF ne contient que ce que montre l'écran « Paiement réussi ».
Future<Uint8List> buildReceiptPdf(PaymentReceipt receipt) async {
  final document = pw.Document(title: 'Reçu 2W ${receipt.reference}');
  const orange = PdfColor.fromInt(0xFFFF6B00);
  const grey = PdfColor.fromInt(0xFF666666);

  pw.Widget line(String label, String value) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: const pw.TextStyle(color: grey, fontSize: 11)),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ),
  );

  document.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a6,
      margin: const pw.EdgeInsets.all(24),
      build: (context) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            '2W',
            style: pw.TextStyle(
              color: orange,
              fontSize: 28,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text(
            'Reçu de paiement',
            style: const pw.TextStyle(color: grey, fontSize: 12),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            formatFcfa(receipt.amount),
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300),
          line('Payé par', receipt.payerName),
          line('Payé à', receipt.merchantName),
          line('ID marchand', receipt.merchantCode),
          line('Date', formatReceiptDate(receipt.createdAt)),
          line('Référence', receipt.reference),
          line('Nouveau solde', formatFcfa(receipt.newBalance)),
          pw.Divider(color: PdfColors.grey300),
          pw.Spacer(),
          pw.Text(
            'World-Wallet · Paiement par QR code',
            style: const pw.TextStyle(color: grey, fontSize: 9),
          ),
        ],
      ),
    ),
  );
  return document.save();
}

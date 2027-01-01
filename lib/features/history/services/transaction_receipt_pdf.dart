import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/utils/amount_format.dart';
import '../../home/models/transaction_item.dart';
import '../models/transaction_detail.dart';

/// Le reçu d'une opération de l'historique en PDF (une page A6). Le PDF ne contient que ce
/// que montre l'écran « Détail ».
Future<Uint8List> buildTransactionReceiptPdf(TransactionItem item) async {
  final document = pw.Document(title: 'Reçu 2W ${item.reference}');
  const orange = PdfColor.fromInt(0xFFFF6B00);
  const grey = PdfColor.fromInt(0xFF666666);

  pw.Widget line(DetailLine row) => pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 4),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          row.label,
          style: const pw.TextStyle(color: grey, fontSize: 11),
        ),
        pw.Flexible(
          child: pw.Text(
            row.value,
            textAlign: pw.TextAlign.right,
            style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
          ),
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
            item.headline,
            style: const pw.TextStyle(color: grey, fontSize: 12),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            '${item.isCredit ? '+' : '-'} ${formatFcfa(item.amount)}',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 12),
          pw.Divider(color: PdfColors.grey300),
          for (final row in item.detailLines) line(row),
          pw.Divider(color: PdfColors.grey300),
          pw.Spacer(),
          pw.Text(
            'World-Wallet · Reçu',
            style: const pw.TextStyle(color: grey, fontSize: 9),
          ),
        ],
      ),
    ),
  );
  return document.save();
}

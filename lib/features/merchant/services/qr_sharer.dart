import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import 'qr_poster.dart';

/// Partage ou imprime le QR code d'un marchand (remplaçable dans les tests).
abstract class QrSharer {
  /// Ouvre le partage du téléphone (WhatsApp, etc.) avec l'affiche du marchand.
  Future<void> share({required String merchantCode, required String shopName});

  /// Ouvre l'impression du téléphone, qui permet aussi d'enregistrer en PDF.
  Future<void> printOrSave({
    required String merchantCode,
    required String shopName,
  });
}

class SystemQrSharer implements QrSharer {
  @override
  Future<void> share({
    required String merchantCode,
    required String shopName,
  }) async {
    final poster = await buildQrPoster(
      merchantCode: merchantCode,
      shopName: shopName,
      logo: await loadQrLogo(),
    );
    final folder = await getTemporaryDirectory();
    final file = File('${folder.path}/qr-$merchantCode.png');
    await file.writeAsBytes(poster, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'image/png')],
        text:
            'Payez $shopName avec 2W : scannez ce QR code ou saisissez '
            "l'ID $merchantCode.",
      ),
    );
  }

  @override
  Future<void> printOrSave({
    required String merchantCode,
    required String shopName,
  }) async {
    final poster = await buildQrPoster(
      merchantCode: merchantCode,
      shopName: shopName,
      logo: await loadQrLogo(),
    );
    final document = pw.Document(title: 'QR code 2W $merchantCode')
      ..addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a5,
          margin: const pw.EdgeInsets.all(16),
          build: (_) => pw.Center(
            child: pw.Image(pw.MemoryImage(poster), fit: pw.BoxFit.contain),
          ),
        ),
      );
    await Printing.layoutPdf(
      name: 'qr-2w-$merchantCode.pdf',
      onLayout: (_) => document.save(),
    );
  }
}

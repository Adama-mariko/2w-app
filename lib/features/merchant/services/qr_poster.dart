import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/theme/app_colors.dart';

/// Logo affiché au centre du QR code (provisoire : remplacé par le vrai logo de World-Wallet).
const String qrLogoAsset = 'assets/branding/icon.png';

/// Charge le logo pour le dessiner au centre du QR code.
Future<ui.Image> loadQrLogo([AssetBundle? bundle]) async {
  final data = await (bundle ?? rootBundle).load(qrLogoAsset);
  final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
  return (await codec.getNextFrame()).image;
}

/// Le QR code d'un marchand : son ID, rien d'autre. Le client le lit avec le scanner de 2W.
QrPainter qrPainterFor(
  String merchantCode, {
  ui.Image? logo,
  double logoSize = 0,
}) {
  return QrPainter(
    data: merchantCode,
    version: QrVersions.auto,
    // Niveau H : le QR reste lisible même avec le logo au centre.
    errorCorrectionLevel: QrErrorCorrectLevel.H,
    eyeStyle: const QrEyeStyle(
      eyeShape: QrEyeShape.square,
      color: AppColors.ink,
    ),
    dataModuleStyle: const QrDataModuleStyle(
      dataModuleShape: QrDataModuleShape.square,
      color: AppColors.ink,
    ),
    embeddedImage: logo,
    embeddedImageStyle: QrEmbeddedImageStyle(size: Size(logoSize, logoSize)),
  );
}

/// L'affiche du marchand (PNG 1080 × 1440) : « 2W », le nom de la boutique, le QR code avec le
/// logo, l'ID et « Scannez pour payer avec 2W ». C'est ce qu'il partage ou imprime.
Future<Uint8List> buildQrPoster({
  required String merchantCode,
  required String shopName,
  ui.Image? logo,
}) async {
  const width = 1080.0;
  const height = 1440.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(
    recorder,
    const ui.Rect.fromLTWH(0, 0, width, height),
  );

  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, width, height),
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, width, 190),
    ui.Paint()..color = AppColors.primary,
  );
  _centered(
    canvas,
    '2W',
    40,
    width,
    const TextStyle(
      color: ui.Color(0xFFFFFFFF),
      fontSize: 110,
      fontWeight: FontWeight.w800,
      letterSpacing: 4,
    ),
  );
  _centered(
    canvas,
    shopName,
    250,
    width - 160,
    const TextStyle(
      color: AppColors.ink,
      fontSize: 72,
      fontWeight: FontWeight.w800,
    ),
    maxLines: 2,
  );

  const qrSize = 760.0;
  canvas.save();
  canvas.translate((width - qrSize) / 2, 470);
  qrPainterFor(
    merchantCode,
    logo: logo,
    logoSize: qrSize * 0.2,
  ).paint(canvas, const ui.Size(qrSize, qrSize));
  canvas.restore();

  _centered(
    canvas,
    merchantCode,
    1270,
    width,
    const TextStyle(
      color: AppColors.primary,
      fontSize: 80,
      fontWeight: FontWeight.w800,
      letterSpacing: 3,
    ),
  );
  _centered(
    canvas,
    'Scannez pour payer avec 2W',
    1365,
    width,
    const TextStyle(color: AppColors.textSecondary, fontSize: 44),
  );

  final image = await recorder.endRecording().toImage(
    width.toInt(),
    height.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return bytes!.buffer.asUint8List();
}

void _centered(
  ui.Canvas canvas,
  String text,
  double top,
  double maxWidth,
  TextStyle style, {
  int maxLines = 1,
}) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: maxWidth);
  const canvasWidth = 1080.0;
  painter.paint(canvas, Offset((canvasWidth - painter.width) / 2, top));
}

import 'dart:math' as math;
import 'dart:ui';

/// Ce que l'on photographie : chaque cas a son cadre de visée et sa caméra.
enum CaptureGuide {
  idFront(
    title: 'CNI · recto',
    instruction: 'Placez le recto de votre CNI dans le cadre',
  ),
  idBack(
    title: 'CNI · verso',
    instruction: 'Placez le verso de votre CNI dans le cadre',
  ),
  selfie(
    title: 'Votre photo',
    instruction: 'Placez votre visage dans l\'ovale',
  );

  const CaptureGuide({required this.title, required this.instruction});

  final String title;
  final String instruction;

  /// Le selfie se prend avec la caméra avant, les CNI avec la caméra arrière.
  bool get usesFrontCamera => this == CaptureGuide.selfie;

  bool get isDocument => this != CaptureGuide.selfie;
}

/// Format d'une carte d'identité (ID-1 : 85,6 × 54 mm).
const double idCardRatio = 85.6 / 54;

/// Le cadre de visée, centré un peu au-dessus du milieu pour laisser la place au bouton.
/// Le même rectangle sert à dessiner le cadre ET à recadrer la photo.
Rect captureFrame(CaptureGuide guide, Size view) {
  final double width;
  final double height;
  if (guide.isDocument) {
    width = view.width - 40;
    height = width / idCardRatio;
  } else {
    width = view.width * 0.72;
    height = math.min(width * 1.3, view.height * 0.6);
  }
  final left = (view.width - width) / 2;
  final top = (view.height - height) / 2 - view.height * 0.05;
  return Rect.fromLTWH(left, top, width, height);
}

/// Retrouve, dans la photo prise, la zone qui était visible dans le cadre à l'écran.
/// L'aperçu remplit l'écran en « cover » : l'image est agrandie puis rognée sur les bords.
Rect frameInImage({
  required Size image,
  required Size view,
  required Rect frame,
}) {
  final scale = math.max(view.width / image.width, view.height / image.height);
  final dx = (image.width * scale - view.width) / 2;
  final dy = (image.height * scale - view.height) / 2;
  final rect = Rect.fromLTRB(
    (frame.left + dx) / scale,
    (frame.top + dy) / scale,
    (frame.right + dx) / scale,
    (frame.bottom + dy) / scale,
  );
  return rect.intersect(Offset.zero & image);
}

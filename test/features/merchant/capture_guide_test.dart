import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/camera/capture_guide.dart';

void main() {
  const view = Size(360, 780);

  test('la caméra avant sert au selfie, l\'arrière aux CNI', () {
    expect(CaptureGuide.selfie.usesFrontCamera, isTrue);
    expect(CaptureGuide.idFront.usesFrontCamera, isFalse);
    expect(CaptureGuide.idBack.usesFrontCamera, isFalse);
  });

  test('le cadre d\'une CNI a le format d\'une carte (85,6 × 54 mm)', () {
    final frame = captureFrame(CaptureGuide.idFront, view);

    expect(frame.width / frame.height, closeTo(idCardRatio, 0.001));
    expect(frame.width, 320);
  });

  test('le cadre est centré en largeur et reste dans l\'écran', () {
    for (final guide in CaptureGuide.values) {
      final frame = captureFrame(guide, view);
      expect(
        frame.center.dx,
        closeTo(view.width / 2, 0.01),
        reason: guide.name,
      );
      expect((Offset.zero & view).contains(frame.topLeft), isTrue);
      expect((Offset.zero & view).contains(frame.bottomRight), isTrue);
    }
  });

  test('le selfie a un cadre en hauteur (ovale)', () {
    final frame = captureFrame(CaptureGuide.selfie, view);

    expect(frame.height, greaterThan(frame.width));
  });

  group('frameInImage', () {
    test('même forme : simple changement d\'échelle', () {
      final area = frameInImage(
        image: const Size(720, 1560),
        view: view,
        frame: const Rect.fromLTWH(20, 100, 320, 200),
      );

      expect(area, const Rect.fromLTWH(40, 200, 640, 400));
    });

    test('image plus large que l\'écran : les bords sont rognés', () {
      // Écran 100×200, image 400×400 : échelle 0,5, 100 px rognés de chaque côté en largeur.
      final area = frameInImage(
        image: const Size(400, 400),
        view: const Size(100, 200),
        frame: const Rect.fromLTWH(0, 0, 100, 100),
      );

      expect(area, const Rect.fromLTWH(100, 0, 200, 200));
    });

    test('ne sort jamais de l\'image', () {
      final area = frameInImage(
        image: const Size(100, 100),
        view: const Size(100, 100),
        frame: const Rect.fromLTWH(-20, -20, 200, 200),
      );

      expect(area, const Rect.fromLTWH(0, 0, 100, 100));
    });
  });
}

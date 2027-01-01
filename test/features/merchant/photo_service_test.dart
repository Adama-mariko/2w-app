import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:two_w/core/services/photo_service.dart';

void main() {
  Uint8List png(int width, int height) => Uint8List.fromList(
    img.encodePng(img.Image(width: width, height: height)),
  );

  bool isJpeg(Uint8List bytes) => bytes[0] == 0xFF && bytes[1] == 0xD8;

  test('un PNG ressort en JPEG', () {
    final out = compressToJpeg(png(200, 100));

    expect(isJpeg(out), isTrue);
    final decoded = img.decodeJpg(out)!;
    expect((decoded.width, decoded.height), (200, 100));
  });

  test('une grande photo paysage est ramenée à 1280 px de large', () {
    final decoded = img.decodeJpg(compressToJpeg(png(3000, 2000)))!;

    expect(decoded.width, maxPhotoSide);
    expect(decoded.height, closeTo(853, 1));
  });

  test('une grande photo portrait est ramenée à 1280 px de haut', () {
    final decoded = img.decodeJpg(compressToJpeg(png(1500, 3000)))!;

    expect(decoded.height, maxPhotoSide);
    expect(decoded.width, 640);
  });

  test('une petite photo garde sa taille', () {
    final decoded = img.decodeJpg(compressToJpeg(png(640, 480)))!;

    expect((decoded.width, decoded.height), (640, 480));
  });

  test('la photo reste sous la limite de 5 Mo de Storage', () {
    final out = compressToJpeg(png(4000, 4000));

    expect(out.length, lessThan(5 * 1024 * 1024));
  });

  test('des octets qui ne sont pas une image : erreur claire', () {
    expect(
      () => compressToJpeg(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });

  group('recadrage sur le cadre de visée', () {
    // Une image à damier : la moitié gauche rouge, la moitié droite bleue.
    Uint8List twoTone(int width, int height) {
      final image = img.Image(width: width, height: height);
      for (final p in image) {
        p.setRgb(p.x < width ~/ 2 ? 255 : 0, 0, p.x < width ~/ 2 ? 0 : 255);
      }
      return Uint8List.fromList(img.encodePng(image));
    }

    test('ne garde que la zone du cadre', () {
      // Écran 100×200, image 400×800 (même forme) : échelle 0,25.
      const view = Size(100, 200);
      const frame = Rect.fromLTWH(10, 20, 40, 60);

      final out = img.decodeJpg(
        compressToJpeg(twoTone(400, 800), frame: frame, view: view),
      )!;

      expect((out.width, out.height), (160, 240));
    });

    test('un cadre sur la moitié gauche ne contient que du rouge', () {
      const view = Size(100, 200);
      const frame = Rect.fromLTWH(0, 50, 40, 40);

      final out = img.decodeJpg(
        compressToJpeg(twoTone(400, 800), frame: frame, view: view),
      )!;

      final pixel = out.getPixel(out.width ~/ 2, out.height ~/ 2);
      expect(pixel.r, greaterThan(200));
      expect(pixel.b, lessThan(60));
    });

    test('sans cadre, la photo entière est gardée', () {
      final out = img.decodeJpg(compressToJpeg(twoTone(400, 800)))!;

      expect((out.width, out.height), (400, 800));
    });
  });
}

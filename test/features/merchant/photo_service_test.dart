import 'dart:typed_data';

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
}

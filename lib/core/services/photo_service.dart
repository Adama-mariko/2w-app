import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

/// D'où vient la photo : l'appareil photo ou la galerie.
enum PhotoSource { camera, gallery }

/// Prend ou choisit une photo et la rend toujours en JPEG léger (exigé par les règles Storage :
/// JPEG, moins de 5 Mo).
abstract class PhotoService {
  /// `null` si l'utilisateur annule. [frontCamera] : caméra avant (selfie).
  Future<Uint8List?> pick(PhotoSource source, {bool frontCamera = false});
}

/// Côté le plus long d'une photo envoyée, en pixels : lisible pour une CNI, léger pour le réseau.
const int maxPhotoSide = 1280;
const int photoQuality = 80;

/// Redimensionne et ré-encode en JPEG. Pure et testable.
/// Lance [FormatException] si les octets ne sont pas une image.
Uint8List compressToJpeg(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Image illisible');
  final oriented = img.bakeOrientation(decoded);
  final longest = oriented.width > oriented.height
      ? oriented.width
      : oriented.height;
  final resized = longest > maxPhotoSide
      ? img.copyResize(
          oriented,
          width: oriented.width >= oriented.height ? maxPhotoSide : null,
          height: oriented.height > oriented.width ? maxPhotoSide : null,
        )
      : oriented;
  return Uint8List.fromList(img.encodeJpg(resized, quality: photoQuality));
}

class ImagePickerPhotoService implements PhotoService {
  ImagePickerPhotoService([ImagePicker? picker])
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> pick(
    PhotoSource source, {
    bool frontCamera = false,
  }) async {
    final file = await _picker.pickImage(
      source: source == PhotoSource.camera
          ? ImageSource.camera
          : ImageSource.gallery,
      preferredCameraDevice: frontCamera
          ? CameraDevice.front
          : CameraDevice.rear,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    // Le décodage d'une grande photo est lent : hors du fil d'affichage.
    return compute(compressToJpeg, bytes);
  }
}

import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../camera/camera_capture_view.dart';
import '../camera/capture_guide.dart';

/// Prend une photo avec la caméra de l'app (cadre de visée) et la rend toujours en JPEG léger,
/// comme l'exigent les règles Storage : JPEG, moins de 5 Mo.
abstract class PhotoService {
  /// `null` si l'utilisateur ferme la caméra sans prendre de photo.
  Future<Uint8List?> capture(CaptureGuide guide);
}

/// Côté le plus long d'une photo envoyée, en pixels : lisible pour une CNI, léger pour le réseau.
const int maxPhotoSide = 1280;
const int photoQuality = 80;

/// Redresse, recadre sur [frame] (zone du cadre de visée, en pixels de l'écran [view]) si elle est
/// donnée, réduit à [maxPhotoSide] puis encode en JPEG. Pure et testable.
/// Lance [FormatException] si les octets ne sont pas une image.
Uint8List compressToJpeg(Uint8List bytes, {Rect? frame, Size? view}) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Image illisible');
  var image = img.bakeOrientation(decoded);

  if (frame != null && view != null) {
    final area = frameInImage(
      image: Size(image.width.toDouble(), image.height.toDouble()),
      view: view,
      frame: frame,
    );
    if (area.width >= 1 && area.height >= 1) {
      image = img.copyCrop(
        image,
        x: area.left.round(),
        y: area.top.round(),
        width: area.width.round(),
        height: area.height.round(),
      );
    }
  }

  final longest = image.width > image.height ? image.width : image.height;
  if (longest > maxPhotoSide) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? maxPhotoSide : null,
      height: image.height > image.width ? maxPhotoSide : null,
    );
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: photoQuality));
}

/// Les paramètres d'un traitement de photo, envoyés à un autre fil d'exécution.
class _Job {
  const _Job(this.bytes, this.frame, this.view);

  final Uint8List bytes;
  final Rect frame;
  final Size view;
}

Uint8List _run(_Job job) =>
    compressToJpeg(job.bytes, frame: job.frame, view: job.view);

class CameraPhotoService implements PhotoService {
  @override
  Future<Uint8List?> capture(CaptureGuide guide) async {
    final shot = await Get.to<CapturedShot>(
      () => CameraCaptureView(guide: guide),
      fullscreenDialog: true,
    );
    if (shot == null) return null;
    // Le décodage d'une grande photo est lent : hors du fil d'affichage.
    return compute(_run, _Job(shot.bytes, shot.frame, shot.view));
  }
}

Uint8List _compressPlain(Uint8List bytes) => compressToJpeg(bytes);

/// Ouvre l'appareil photo du téléphone (sa propre application, caméra avant de préférence)
/// sans cadre de visée : pour la photo de profil. La photo est rendue en JPEG léger.
class SystemCameraPhotoService implements PhotoService {
  SystemCameraPhotoService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<Uint8List?> capture(CaptureGuide guide) async {
    final shot = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
      maxWidth: maxPhotoSide.toDouble(),
      maxHeight: maxPhotoSide.toDouble(),
      imageQuality: photoQuality,
    );
    if (shot == null) return null;
    return compute(_compressPlain, await shot.readAsBytes());
  }
}

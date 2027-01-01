import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image/image.dart' as img;

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/functions_client.dart';
import '../../../core/network/network_error.dart';
import '../../auth/models/user_profile.dart';
import 'profile_repository.dart';

/// Côté le plus long d'une photo de profil : petite, car les règles Storage limitent à 2 Mo.
const int avatarSide = 512;

/// Réduit une photo en JPEG carré-compatible de [avatarSide] pixels au plus. Pure et testable.
/// Lance [FormatException] si les octets ne sont pas une image.
Uint8List shrinkAvatar(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) throw const FormatException('Image illisible');
  var image = img.bakeOrientation(decoded);
  final longest = image.width > image.height ? image.width : image.height;
  if (longest > avatarSide) {
    image = img.copyResize(
      image,
      width: image.width >= image.height ? avatarSide : null,
      height: image.height > image.width ? avatarSide : null,
    );
  }
  return Uint8List.fromList(img.encodeJpg(image, quality: 80));
}

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    required this.functions,
    required this.auth,
    required this.storage,
    required this.cache,
  });

  static const String cacheKey = 'avatar';
  static const int maxAvatarBytes = 2 * 1024 * 1024;
  static const Duration uploadTimeout = Duration(seconds: 60);
  static const Duration downloadTimeout = Duration(seconds: 8);

  final FunctionsClient functions;
  final FirebaseAuth auth;
  final FirebaseStorage storage;
  final LocalCache cache;

  String? get _uid => auth.currentUser?.uid;

  @override
  Future<Uint8List?> loadAvatar(UserProfile profile) async {
    final uid = _uid;
    final path = profile.photoPath;
    if (uid == null) return null;
    if (path == null) {
      await cache.remove(uid, cacheKey);
      return null;
    }

    try {
      final data = await storage
          .ref(path)
          .getData(maxAvatarBytes)
          .timeout(downloadTimeout);
      if (data == null) return _cached(uid);
      await cache.putJson(uid, cacheKey, {'data': base64Encode(data)});
      return data;
    } catch (_) {
      AppLogger.w('Photo de profil indisponible, essai avec le cache');
      return _cached(uid);
    }
  }

  Uint8List? _cached(String uid) {
    final encoded = cache.getMap(uid, cacheKey)?.data['data'];
    if (encoded is! String) return null;
    try {
      return base64Decode(encoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Either<NetworkError, Unit>> save({
    String? name,
    Uint8List? photo,
    bool removePhoto = false,
  }) async {
    final uid = _uid;
    if (uid == null) {
      return const Left(
        NetworkError(
          id: 'unauthenticated',
          message: 'Connectez-vous pour continuer.',
        ),
      );
    }

    if (photo != null) {
      try {
        await storage
            .ref('users/$uid/avatar.jpg')
            .putData(photo, SettableMetadata(contentType: 'image/jpeg'))
            .timeout(uploadTimeout);
      } on TimeoutException {
        return Left(NetworkError.timeout());
      } catch (_) {
        AppLogger.w('Envoi de la photo de profil impossible');
        return Left(NetworkError.unavailable());
      }
    }

    final result = await functions.call('updateProfile', {
      'name': ?name,
      if (photo != null) 'photo': 'set' else if (removePhoto) 'photo': 'remove',
    });
    if (result.isRight()) {
      if (photo != null) {
        await cache.putJson(uid, cacheKey, {'data': base64Encode(photo)});
      } else if (removePhoto) {
        await cache.remove(uid, cacheKey);
      }
    }
    return result.map((_) => unit);
  }
}

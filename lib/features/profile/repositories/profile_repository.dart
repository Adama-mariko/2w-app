import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../../auth/models/user_profile.dart';

abstract class ProfileRepository {
  /// La photo de profil (JPEG), ou `null` s'il n'y en a pas. Sans réseau : la dernière connue.
  Future<Uint8List?> loadAvatar(UserProfile profile);

  /// Enregistre le nom et/ou la photo en un seul appel à l'API.
  /// [photo] : JPEG déjà réduit ; [removePhoto] : retire la photo actuelle.
  Future<Either<NetworkError, Unit>> save({
    String? name,
    Uint8List? photo,
    bool removePhoto = false,
  });
}

import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/notifications/services/push_service.dart';
import 'package:two_w/features/profile/repositories/profile_repository.dart';

/// Profil de test : on règle la photo et la réponse, il garde les enregistrements.
class FakeProfileRepository implements ProfileRepository {
  Uint8List? avatar;
  Either<NetworkError, Unit> saveResponse = const Right(unit);
  final List<({String? name, Uint8List? photo, bool remove})> saved = [];

  @override
  Future<Uint8List?> loadAvatar(UserProfile profile) async => avatar;

  @override
  Future<Either<NetworkError, Unit>> save({
    String? name,
    Uint8List? photo,
    bool removePhoto = false,
  }) async {
    saved.add((name: name, photo: photo, remove: removePhoto));
    return saveResponse;
  }
}

class FakePushService implements PushService {
  int registers = 0;
  int unregisters = 0;

  @override
  Future<void> register() async => registers++;

  @override
  Future<void> unregister() async => unregisters++;
}

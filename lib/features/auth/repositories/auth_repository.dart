import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../models/login_result.dart';
import '../models/user_profile.dart';

/// Tout ce que l'app fait avec le compte : créer, ouvrir, quitter une session.
abstract class AuthRepository {
  /// Vrai quand une session est déjà ouverte sur ce téléphone.
  bool get isSignedIn;

  /// Vrai quand un compte a déjà été créé ou ouvert sur ce téléphone (écran de départ).
  bool get hasAccountOnDevice;

  Future<Either<NetworkError, UserProfile>> register({
    required String name,
    required String phone,
    required String pin,
  });

  Future<Either<NetworkError, LoginResult>> login({
    required String phone,
    required String pin,
  });

  Future<Either<NetworkError, Unit>> changePin({
    required String currentPin,
    required String newPin,
  });

  /// Le compte : depuis le serveur, ou à défaut depuis le cache quand il n'y a pas de réseau.
  Future<Either<NetworkError, UserProfile>> loadProfile();

  /// Ferme la session et efface le cache local.
  Future<void> signOut();
}

import 'package:equatable/equatable.dart';

import 'user_profile.dart';

/// Résultat d'une connexion réussie.
class LoginResult extends Equatable {
  const LoginResult({required this.profile, required this.mustChangePin});

  final UserProfile profile;

  /// Vrai après une réinitialisation par l'admin : il faut choisir un nouveau PIN.
  final bool mustChangePin;

  @override
  List<Object?> get props => [profile, mustChangePin];
}

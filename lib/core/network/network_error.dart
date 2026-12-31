import 'package:cloud_functions/cloud_functions.dart';
import 'package:equatable/equatable.dart';

/// Erreur renvoyée par `2w-api`, sous la forme `{id, message, extras}`.
///
/// L'[id] est stable : l'app s'en sert pour choisir l'écran (PIN incorrect, solde insuffisant…).
/// Le [message] est déjà en français et peut s'afficher tel quel.
class NetworkError extends Equatable implements Exception {
  const NetworkError({
    required this.id,
    required this.message,
    this.extras = const {},
    this.statusCode,
  });

  final String id;
  final String message;
  final Map<String, dynamic> extras;
  final int? statusCode;

  static const String networkUnavailableId = 'network_unavailable';
  static const String timeoutId = 'timeout';
  static const String unknownId = 'unknown_error';

  /// Pas de réseau : rien n'a pu partir.
  factory NetworkError.unavailable() => const NetworkError(
    id: networkUnavailableId,
    message: 'Connexion impossible. Vérifiez votre réseau et réessayez.',
  );

  /// Pas de réponse à temps : pour un paiement, le résultat est incertain.
  factory NetworkError.timeout() => const NetworkError(
    id: timeoutId,
    message: 'Le serveur met trop de temps à répondre.',
  );

  factory NetworkError.unknown() => const NetworkError(
    id: unknownId,
    message: 'Une erreur est survenue. Réessayez dans un instant.',
  );

  /// Lit l'erreur d'un appel de fonction Firebase.
  factory NetworkError.fromFunctionsException(
    FirebaseFunctionsException error,
  ) {
    switch (error.code) {
      case 'unavailable':
        return NetworkError.unavailable();
      case 'deadline-exceeded':
        return NetworkError.timeout();
    }

    final details = error.details;
    if (details is Map) {
      final id = details['id'];
      final extras = details['extras'];
      return NetworkError(
        id: id is String ? id : error.code,
        message:
            _text(details['message']) ??
            _text(error.message) ??
            NetworkError.unknown().message,
        extras: extras is Map ? Map<String, dynamic>.from(extras) : const {},
        statusCode: _statusOf(error.code),
      );
    }

    return NetworkError(
      id: error.code,
      message: _text(error.message) ?? NetworkError.unknown().message,
      statusCode: _statusOf(error.code),
    );
  }

  static String? _text(Object? value) =>
      value is String && value.isNotEmpty ? value : null;

  /// Équivalent HTTP du code Firebase, pour les journaux.
  static int? _statusOf(String code) => switch (code) {
    'invalid-argument' => 400,
    'unauthenticated' => 401,
    'permission-denied' => 403,
    'not-found' => 404,
    'already-exists' => 409,
    'failed-precondition' => 412,
    'resource-exhausted' => 429,
    'internal' => 500,
    _ => null,
  };

  @override
  List<Object?> get props => [id, message, extras, statusCode];

  @override
  String toString() => 'NetworkError($id: $message)';
}

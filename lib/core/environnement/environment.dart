import 'package:firebase_core/firebase_core.dart';

/// Adresse des émulateurs Firebase quand l'app tourne en local.
class EmulatorConfig {
  const EmulatorConfig({
    required this.host,
    this.authPort = 9099,
    this.firestorePort = 8080,
    this.functionsPort = 5001,
    this.storagePort = 9199,
  });

  final String host;
  final int authPort;
  final int firestorePort;
  final int functionsPort;
  final int storagePort;
}

/// Un environnement = un projet Firebase (ou les émulateurs) vers lequel l'app pointe.
abstract class Environment {
  const Environment();

  String get name;

  /// Région des Cloud Functions (la même que `2w-api`).
  String get functionsRegion => 'europe-west1';

  /// Vrai pour l'environnement livré aux utilisateurs.
  bool get isProduction => false;

  /// Non nul seulement en local : l'app se branche sur les émulateurs.
  EmulatorConfig? get emulator => null;

  /// Options Firebase écrites à la main (local). Nul : on lit `google-services.json`.
  FirebaseOptions? get firebaseOptions => null;
}

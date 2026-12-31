import 'environment.dart';

/// Projet Firebase de test. Ajoutez son `android/app/google-services.json` (jamais committé).
class EnvironnementDev extends Environment {
  const EnvironnementDev();

  @override
  String get name => 'dev';
}

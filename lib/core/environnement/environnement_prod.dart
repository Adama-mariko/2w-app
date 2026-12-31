import 'environment.dart';

/// Projet Firebase livré aux utilisateurs. Ajoutez son `android/app/google-services.json`
/// (jamais committé).
class EnvironnementProd extends Environment {
  const EnvironnementProd();

  @override
  String get name => 'prod';

  @override
  bool get isProduction => true;
}

import 'bootstrap.dart';
import 'core/environnement/environnement_prod.dart';

/// Point d'entrée par défaut : la production. Pour travailler, utilisez `main_local.dart`.
void main() => bootstrap(const EnvironnementProd());

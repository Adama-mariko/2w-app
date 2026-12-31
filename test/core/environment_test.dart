import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/environnement/environnement_dev.dart';
import 'package:two_w/core/environnement/environnement_local.dart';
import 'package:two_w/core/environnement/environnement_prod.dart';

void main() {
  test('local : émulateurs et projet fictif demo-2w', () {
    const environment = EnvironnementLocal();

    expect(environment.emulator.host, '10.0.2.2');
    expect(environment.emulator.functionsPort, 5001);
    expect(environment.firebaseOptions.projectId, 'demo-2w');
    expect(environment.isProduction, isFalse);
  });

  test('dev et prod : pas d\'émulateur, la production est bien marquée', () {
    expect(const EnvironnementDev().emulator, isNull);
    expect(const EnvironnementProd().emulator, isNull);
    expect(const EnvironnementDev().isProduction, isFalse);
    expect(const EnvironnementProd().isProduction, isTrue);
  });

  test('toutes les fonctions sont appelées dans la région de 2w-api', () {
    for (final environment in [
      const EnvironnementLocal(),
      const EnvironnementDev(),
      const EnvironnementProd(),
    ]) {
      expect(environment.functionsRegion, 'europe-west1');
    }
  });
}

import 'package:firebase_core/firebase_core.dart';

import 'environment.dart';

/// Émulateurs Firebase lancés sur le PC (`firebase emulators:start` dans `2w-api`).
///
/// Sur l'émulateur Android, le PC se joint par `10.0.2.2` (valeur par défaut). Sur un vrai
/// téléphone, donnez l'adresse IP du PC sur le Wi-Fi :
/// `flutter run -t lib/main_local.dart --dart-define=EMULATOR_HOST=192.168.1.20`
class EnvironnementLocal extends Environment {
  const EnvironnementLocal();

  static const String _host = String.fromEnvironment(
    'EMULATOR_HOST',
    defaultValue: '10.0.2.2',
  );

  @override
  String get name => 'local';

  @override
  EmulatorConfig get emulator => const EmulatorConfig(host: _host);

  /// Projet fictif `demo-2w` : rien ne peut partir vers Google.
  @override
  FirebaseOptions get firebaseOptions => const FirebaseOptions(
    apiKey: 'demo-api-key',
    appId: '1:000000000000:android:0000000000000000',
    messagingSenderId: '000000000000',
    projectId: 'demo-2w',
    storageBucket: 'demo-2w.appspot.com',
  );
}

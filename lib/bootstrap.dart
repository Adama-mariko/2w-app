import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'core/environnement/environment.dart';
import 'core/localization/app_localization.dart';
import 'core/logger/app_logger.dart';
import 'core/network/network_injection_container.dart';
import 'core/routes/routes.dart';
import 'core/theme/app_theme.dart';

/// Démarre l'app pour un environnement : Firebase, injection des dépendances, puis l'interface.
Future<void> bootstrap(Environment environment) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Firebase.initializeApp(options: environment.firebaseOptions);
  _connectEmulators(environment);
  await Hive.initFlutter();
  await initDependencies(environment);

  final emulator = environment.emulator;
  AppLogger.i(
    '2W démarre (${environment.name})'
    '${emulator == null ? '' : ' · émulateurs sur ${emulator.host}'}',
  );
  runApp(TwoWApp(environment: environment));
}

void _connectEmulators(Environment environment) {
  final emulator = environment.emulator;
  if (emulator == null) return;

  FirebaseAuth.instance.useAuthEmulator(emulator.host, emulator.authPort);
  FirebaseFirestore.instance.useFirestoreEmulator(
    emulator.host,
    emulator.firestorePort,
  );
  FirebaseStorage.instance.useStorageEmulator(
    emulator.host,
    emulator.storagePort,
  );
  FirebaseFunctions.instanceFor(
    region: environment.functionsRegion,
  ).useFunctionsEmulator(emulator.host, emulator.functionsPort);
}

class TwoWApp extends StatelessWidget {
  const TwoWApp({super.key, required this.environment});

  final Environment environment;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: '2W',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: appLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      initialRoute: Routes.splash,
      getPages: appPages,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get_it/get_it.dart';

import '../environnement/environment.dart';
import '../hive/local_cache.dart';
import '../storage/cache_key_store.dart';
import 'functions_client.dart';

final GetIt sl = GetIt.instance;

/// Enregistre les services partagés. Les dépôts de chaque fonctionnalité s'y ajoutent.
Future<void> initDependencies(Environment environment) async {
  await sl.reset();
  sl
    ..registerSingleton<Environment>(environment)
    ..registerSingleton<CacheKeyStore>(SecureCacheKeyStore())
    ..registerSingleton<LocalCache>(LocalCache(sl<CacheKeyStore>()))
    ..registerLazySingleton<FirebaseAuth>(() => FirebaseAuth.instance)
    ..registerLazySingleton<FirebaseFirestore>(() => FirebaseFirestore.instance)
    ..registerLazySingleton<FunctionsClient>(
      () => FunctionsClient(
        FirebaseFunctions.instanceFor(region: environment.functionsRegion),
      ),
    );
  await sl<LocalCache>().init();
}

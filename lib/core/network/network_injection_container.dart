import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/repositories/auth_repository.dart';
import '../../features/auth/repositories/auth_repository_impl.dart';
import '../../features/budget/repositories/budget_repository.dart';
import '../../features/budget/repositories/budget_repository_impl.dart';
import '../../features/history/repositories/history_repository.dart';
import '../../features/history/repositories/history_repository_impl.dart';
import '../../features/home/repositories/home_repository.dart';
import '../../features/home/repositories/home_repository_impl.dart';
import '../../features/merchant/repositories/merchant_repository.dart';
import '../../features/merchant/repositories/merchant_repository_impl.dart';
import '../../features/notifications/repositories/notifications_repository.dart';
import '../../features/notifications/repositories/notifications_repository_impl.dart';
import '../../features/notifications/services/push_service.dart';
import '../../features/pay/repositories/pay_repository.dart';
import '../../features/pay/repositories/pay_repository_impl.dart';
import '../../features/profile/repositories/profile_repository.dart';
import '../../features/profile/repositories/profile_repository_impl.dart';
import '../environnement/environment.dart';
import '../hive/local_cache.dart';
import '../preferences/app_preferences.dart';
import '../services/photo_service.dart';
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
    ..registerLazySingleton<FirebaseStorage>(() => FirebaseStorage.instance)
    ..registerLazySingleton<FunctionsClient>(
      () => FunctionsClient(
        FirebaseFunctions.instanceFor(region: environment.functionsRegion),
      ),
    );
  await sl<LocalCache>().init();
  sl
    ..registerSingleton<SharedPreferences>(
      await SharedPreferences.getInstance(),
    )
    ..registerSingleton<AppPreferences>(AppPreferences(sl<SharedPreferences>()))
    ..registerLazySingleton<HomeRepository>(
      () => HomeRepositoryImpl(auth: sl(), firestore: sl(), cache: sl()),
    )
    ..registerLazySingleton<ProfileRepository>(
      () => ProfileRepositoryImpl(
        functions: sl(),
        auth: sl(),
        storage: sl(),
        cache: sl(),
      ),
    )
    ..registerLazySingleton<NotificationsRepository>(
      () =>
          NotificationsRepositoryImpl(auth: sl(), firestore: sl(), cache: sl()),
    )
    ..registerLazySingleton<PushService>(
      () => FirebasePushService(functions: sl()),
    )
    ..registerLazySingleton<BudgetRepository>(
      () => BudgetRepositoryImpl(
        functions: sl(),
        auth: sl(),
        firestore: sl(),
        cache: sl(),
      ),
    )
    ..registerLazySingleton<HistoryRepository>(
      () => HistoryRepositoryImpl(auth: sl(), firestore: sl(), cache: sl()),
    )
    ..registerLazySingleton<PayRepository>(
      () => PayRepositoryImpl(functions: sl(), auth: sl(), cache: sl()),
    )
    ..registerLazySingleton<PhotoService>(CameraPhotoService.new)
    ..registerLazySingleton<MerchantRepository>(
      () => MerchantRepositoryImpl(functions: sl(), auth: sl(), storage: sl()),
    )
    ..registerLazySingleton<AuthRepository>(
      () => AuthRepositoryImpl(
        functions: sl(),
        auth: sl(),
        firestore: sl(),
        cache: sl(),
        preferences: sl(),
      ),
    );
}

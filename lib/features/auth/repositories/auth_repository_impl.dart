import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/functions_client.dart';
import '../../../core/network/network_error.dart';
import '../models/login_result.dart';
import '../models/user_profile.dart';
import 'auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({
    required this.functions,
    required this.auth,
    required this.firestore,
    required this.cache,
    required this.preferences,
  });

  static const String _hasAccountKey = 'has_account';
  static const String profileCacheKey = 'profile';

  final FunctionsClient functions;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final LocalCache cache;
  final SharedPreferences preferences;

  @override
  bool get isSignedIn => auth.currentUser != null;

  @override
  bool get hasAccountOnDevice => preferences.getBool(_hasAccountKey) ?? false;

  @override
  Future<Either<NetworkError, bool>> phoneHasAccount(String phone) async {
    final response = await functions.call('checkPhone', {'phone': phone});
    return response.map((data) => data['exists'] == true);
  }

  @override
  Future<Either<NetworkError, UserProfile>> register({
    required String name,
    required String phone,
    required String pin,
  }) async {
    final response = await functions.call('register', {
      'name': name,
      'phone': phone,
      'pin': pin,
    });
    return response.fold((error) async => Left(error), (data) async {
      final signedIn = await _signIn(data['token']);
      if (signedIn != null) return Left(signedIn);

      final profile = await loadProfile();
      // Le compte vient d'être créé : même si la lecture échoue, on peut continuer.
      return profile.fold(
        (_) => Right(
          UserProfile(
            uid: data['uid'] as String? ?? '',
            name: name,
            phone: phone,
            userCode: data['userCode'] as String? ?? '',
            balance: 0,
          ),
        ),
        Right.new,
      );
    });
  }

  @override
  Future<Either<NetworkError, LoginResult>> login({
    required String phone,
    required String pin,
  }) async {
    final response = await functions.call('login', {
      'phone': phone,
      'pin': pin,
    });
    return response.fold((error) async => Left(error), (data) async {
      final signedIn = await _signIn(data['token']);
      if (signedIn != null) return Left(signedIn);

      final mustChangePin = data['mustChangePin'] == true;
      final profile = await loadProfile();
      return profile.map(
        (value) => LoginResult(profile: value, mustChangePin: mustChangePin),
      );
    });
  }

  @override
  Future<Either<NetworkError, Unit>> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    final response = await functions.call('changePin', {
      'currentPin': currentPin,
      'newPin': newPin,
    });
    return response.map((_) => unit);
  }

  @override
  Future<Either<NetworkError, UserProfile>> loadProfile() async {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      return const Left(
        NetworkError(
          id: 'unauthenticated',
          message: 'Connectez-vous pour continuer.',
        ),
      );
    }

    try {
      final snapshot = await firestore
          .collection('users')
          .doc(uid)
          .get()
          .timeout(const Duration(seconds: 6));
      final data = snapshot.data();
      if (data == null) return Left(NetworkError.unknown());

      final profile = UserProfile.fromFirestore(uid, data);
      await cache.putJson(uid, profileCacheKey, profile.toJson());
      await preferences.setBool(_hasAccountKey, true);
      return Right(profile);
    } catch (error) {
      AppLogger.w('Lecture du profil impossible, essai avec le cache');
      final cached = cache.getMap(uid, profileCacheKey);
      if (cached != null) return Right(UserProfile.fromJson(cached.data));
      return Left(NetworkError.unavailable());
    }
  }

  @override
  Future<void> signOut() async {
    await cache.clear();
    await auth.signOut();
  }

  /// Ouvre la session Firebase avec le jeton renvoyé par l'API. Renvoie une erreur ou null.
  Future<NetworkError?> _signIn(Object? token) async {
    if (token is! String || token.isEmpty) return NetworkError.unknown();
    try {
      await auth.signInWithCustomToken(token);
      return null;
    } on FirebaseAuthException catch (error) {
      AppLogger.w('Ouverture de session refusée : ${error.code}');
      return error.code == 'network-request-failed'
          ? NetworkError.unavailable()
          : NetworkError.unknown();
    }
  }
}

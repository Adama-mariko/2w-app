import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/network_error.dart';
import '../models/merchant_info.dart';
import '../models/transaction_item.dart';
import 'home_repository.dart';

/// Lit Firestore et recopie le résultat dans le cache chiffré : sans réseau, l'accueil
/// affiche la dernière version connue.
class HomeRepositoryImpl implements HomeRepository {
  HomeRepositoryImpl({
    required this.auth,
    required this.firestore,
    required this.cache,
  });

  static const String merchantKey = 'merchant';
  static const String recentKey = 'recent_transactions';
  static const String unreadKey = 'unread_count';
  static const int unreadCap = 10;
  static const Duration _timeout = Duration(seconds: 6);

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final LocalCache cache;

  String? get _uid => auth.currentUser?.uid;

  Either<NetworkError, T> _signedOut<T>() => const Left(
    NetworkError(
      id: 'unauthenticated',
      message: 'Connectez-vous pour continuer.',
    ),
  );

  @override
  Future<Either<NetworkError, MerchantInfo?>> loadMerchant() async {
    final uid = _uid;
    if (uid == null) return _signedOut();

    try {
      final snapshot = await firestore
          .collection('merchants')
          .doc(uid)
          .get()
          .timeout(_timeout);
      final data = snapshot.data();
      final merchant = data == null ? null : MerchantInfo.fromMap(data);
      // `{}` = « pas de demande » : distinct d'un cache vide.
      await cache.putJson(uid, merchantKey, merchant?.toJson() ?? {});
      return Right(merchant);
    } catch (_) {
      AppLogger.w('Lecture du marchand impossible, essai avec le cache');
      final cached = cache.getMap(uid, merchantKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right(MerchantInfo.fromMap(cached.data));
    }
  }

  @override
  Future<Either<NetworkError, List<TransactionItem>>> loadRecentTransactions({
    int limit = 3,
  }) async {
    final uid = _uid;
    if (uid == null) return _signedOut();

    try {
      final snapshot = await firestore
          .collection('transactions')
          .where('participants', arrayContains: uid)
          .where('status', isEqualTo: 'success')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get()
          .timeout(_timeout);

      final items = <TransactionItem>[
        for (final doc in snapshot.docs)
          ?TransactionItem.fromFirestore(doc.id, doc.data(), uid: uid),
      ];
      await cache.putJson(uid, recentKey, [
        for (final item in items) item.toJson(),
      ]);
      return Right(items);
    } catch (_) {
      AppLogger.w('Lecture des transactions impossible, essai avec le cache');
      final cached = cache.getMapList(uid, recentKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right([
        for (final json in cached.data.take(limit))
          TransactionItem.fromJson(json),
      ]);
    }
  }

  @override
  Future<Either<NetworkError, int>> loadUnreadCount() async {
    final uid = _uid;
    if (uid == null) return _signedOut();

    try {
      final snapshot = await firestore
          .collection('notifications')
          .where('uid', isEqualTo: uid)
          .where('read', isEqualTo: false)
          .limit(unreadCap)
          .get()
          .timeout(_timeout);
      final count = snapshot.docs.length;
      await cache.putJson(uid, unreadKey, {'count': count});
      return Right(count);
    } catch (_) {
      AppLogger.w('Lecture des notifications impossible, essai avec le cache');
      final cached = cache.getMap(uid, unreadKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right((cached.data['count'] as num?)?.toInt() ?? 0);
    }
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/network_error.dart';
import '../../home/models/transaction_item.dart';
import 'history_repository.dart';

class HistoryRepositoryImpl implements HistoryRepository {
  HistoryRepositoryImpl({
    required this.auth,
    required this.firestore,
    required this.cache,
  });

  static const String cacheKey = 'history';
  static const Duration _timeout = Duration(seconds: 8);

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final LocalCache cache;

  @override
  Future<Either<NetworkError, List<TransactionItem>>> loadTransactions({
    int limit = HistoryRepository.pageSize,
  }) async {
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
      await cache.putJson(uid, cacheKey, [
        for (final item in items) item.toJson(),
      ]);
      return Right(items);
    } catch (_) {
      AppLogger.w('Lecture de l\'historique impossible, essai avec le cache');
      final cached = cache.getMapList(uid, cacheKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right([
        for (final json in cached.data.take(limit))
          TransactionItem.fromJson(json),
      ]);
    }
  }
}

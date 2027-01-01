import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/network_error.dart';
import '../models/app_notification.dart';
import 'notifications_repository.dart';

class NotificationsRepositoryImpl implements NotificationsRepository {
  NotificationsRepositoryImpl({
    required this.auth,
    required this.firestore,
    required this.cache,
  });

  static const String cacheKey = 'notifications';
  static const int pageSize = 50;
  static const Duration _timeout = Duration(seconds: 8);

  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final LocalCache cache;

  NetworkError get _signedOut => const NetworkError(
    id: 'unauthenticated',
    message: 'Connectez-vous pour continuer.',
  );

  @override
  Future<Either<NetworkError, List<AppNotification>>> load() async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return Left(_signedOut);

    try {
      final snapshot = await firestore
          .collection('notifications')
          .where('uid', isEqualTo: uid)
          .orderBy('createdAt', descending: true)
          .limit(pageSize)
          .get()
          .timeout(_timeout);
      final items = <AppNotification>[
        for (final doc in snapshot.docs)
          ?AppNotification.fromFirestore(doc.id, doc.data()),
      ];
      await cache.putJson(uid, cacheKey, [
        for (final item in items) item.toJson(),
      ]);
      return Right(items);
    } catch (_) {
      AppLogger.w('Lecture des notifications impossible, essai avec le cache');
      final cached = cache.getMapList(uid, cacheKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right([
        for (final json in cached.data) AppNotification.fromJson(json),
      ]);
    }
  }

  @override
  Future<Either<NetworkError, Unit>> markRead(List<String> ids) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) return Left(_signedOut);
    if (ids.isEmpty) return const Right(unit);

    try {
      final batch = firestore.batch();
      for (final id in ids) {
        batch.update(firestore.collection('notifications').doc(id), {
          'read': true,
        });
      }
      await batch.commit().timeout(_timeout);
      return const Right(unit);
    } catch (_) {
      AppLogger.w('Marquage des notifications impossible');
      return Left(NetworkError.unavailable());
    }
  }
}

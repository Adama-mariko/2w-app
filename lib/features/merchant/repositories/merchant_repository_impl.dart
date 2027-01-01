import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../../../core/logger/app_logger.dart';
import '../../../core/network/functions_client.dart';
import '../../../core/network/network_error.dart';
import 'merchant_repository.dart';

class MerchantRepositoryImpl implements MerchantRepository {
  MerchantRepositoryImpl({
    required this.functions,
    required this.auth,
    required this.storage,
    this.uploadTimeout = const Duration(seconds: 60),
  });

  final FunctionsClient functions;
  final FirebaseAuth auth;
  final FirebaseStorage storage;

  /// Sans réseau, Firebase Storage réessaie pendant des minutes : on coupe avant,
  /// pour que l'écran affiche une erreur au lieu de charger sans fin.
  final Duration uploadTimeout;

  @override
  Future<Either<NetworkError, Unit>> submit({
    required String shopName,
    required String location,
    required MerchantDocuments documents,
  }) async {
    final uid = auth.currentUser?.uid;
    if (uid == null) {
      return const Left(
        NetworkError(
          id: 'unauthenticated',
          message: 'Reconnectez-vous pour continuer.',
        ),
      );
    }

    try {
      // Chemins fixes : l'API les relit pour vérifier que les trois pièces existent.
      await Future.wait([
        _upload('merchants/$uid/id_front.jpg', documents.idFront),
        _upload('merchants/$uid/id_back.jpg', documents.idBack),
        _upload('merchants/$uid/photo.jpg', documents.photo),
      ]).timeout(uploadTimeout);
    } on TimeoutException {
      AppLogger.w('Envoi des pièces sans réponse');
      return Left(NetworkError.timeout());
    } on FirebaseException catch (error) {
      AppLogger.w('Envoi des pièces refusé : ${error.code} · ${error.message}');
      return Left(
        error.code == 'unauthorized'
            ? const NetworkError(
                id: 'upload_refused',
                message: 'Une photo a été refusée. Reprenez-la et réessayez.',
              )
            : NetworkError.unavailable(),
      );
    } catch (error, stackTrace) {
      AppLogger.e('Envoi des pièces en échec', error, stackTrace);
      return Left(NetworkError.unavailable());
    }

    final result = await functions.call('becomeMerchant', {
      'shopName': shopName,
      'location': location,
    });
    return result.map((_) => unit);
  }

  Future<void> _upload(String path, Uint8List bytes) => storage
      .ref(path)
      .putData(bytes, SettableMetadata(contentType: 'image/jpeg'));
}

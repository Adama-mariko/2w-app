import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../models/merchant_info.dart';
import '../models/transaction_item.dart';

/// Les données de l'accueil, toutes lues dans Firestore (jamais calculées par l'app).
abstract class HomeRepository {
  /// La demande marchand de l'utilisateur, ou `null` s'il n'en a pas fait.
  Future<Either<NetworkError, MerchantInfo?>> loadMerchant();

  /// Les dernières opérations réussies, de la plus récente à la plus ancienne.
  Future<Either<NetworkError, List<TransactionItem>>> loadRecentTransactions({
    int limit = 3,
  });

  /// Nombre de notifications non lues (plafonné à 10 : la pastille affiche « 9+ »).
  Future<Either<NetworkError, int>> loadUnreadCount();
}

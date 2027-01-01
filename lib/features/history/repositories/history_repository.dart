import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../../home/models/transaction_item.dart';

/// Toutes les opérations réussies de l'utilisateur, lues dans Firestore (jamais calculées).
abstract class HistoryRepository {
  /// Les [limit] dernières opérations, de la plus récente à la plus ancienne.
  /// Sans réseau : la dernière liste connue.
  Future<Either<NetworkError, List<TransactionItem>>> loadTransactions({
    int limit = pageSize,
  });

  static const int pageSize = 50;
}

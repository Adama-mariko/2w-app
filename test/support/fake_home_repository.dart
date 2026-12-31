import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/models/transaction_item.dart';
import 'package:two_w/features/home/repositories/home_repository.dart';

/// Dépôt d'accueil de test : on règle les réponses.
class FakeHomeRepository implements HomeRepository {
  Either<NetworkError, MerchantInfo?> merchantResponse = const Right(null);
  Either<NetworkError, List<TransactionItem>> transactionsResponse =
      const Right([]);
  Either<NetworkError, int> unreadResponse = const Right(0);

  int loads = 0;

  @override
  Future<Either<NetworkError, MerchantInfo?>> loadMerchant() async {
    loads++;
    return merchantResponse;
  }

  @override
  Future<Either<NetworkError, List<TransactionItem>>> loadRecentTransactions({
    int limit = 3,
  }) async => transactionsResponse;

  @override
  Future<Either<NetworkError, int>> loadUnreadCount() async => unreadResponse;
}

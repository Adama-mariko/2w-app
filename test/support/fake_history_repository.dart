import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/history/repositories/history_repository.dart';
import 'package:two_w/features/home/models/transaction_item.dart';

/// Historique de test : on règle la liste complète, il en rend les [limit] premières.
class FakeHistoryRepository implements HistoryRepository {
  List<TransactionItem> all = [];
  NetworkError? failure;
  final List<int> limits = [];

  @override
  Future<Either<NetworkError, List<TransactionItem>>> loadTransactions({
    int limit = HistoryRepository.pageSize,
  }) async {
    limits.add(limit);
    final error = failure;
    if (error != null) return Left(error);
    return Right(all.take(limit).toList());
  }
}

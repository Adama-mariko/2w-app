import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/logger/app_logger.dart';
import '../../../core/network/functions_client.dart';
import '../../../core/network/network_error.dart';
import '../models/budget.dart';
import '../models/expense.dart';
import 'budget_repository.dart';

class BudgetRepositoryImpl implements BudgetRepository {
  BudgetRepositoryImpl({
    required this.functions,
    required this.auth,
    required this.firestore,
    required this.cache,
  });

  static const String budgetKey = 'budget';
  static const String expensesKey = 'expenses';
  static const int expensesLimit = 200;
  static const Duration _timeout = Duration(seconds: 8);

  final FunctionsClient functions;
  final FirebaseAuth auth;
  final FirebaseFirestore firestore;
  final LocalCache cache;

  String? get _uid => auth.currentUser?.uid;

  @override
  Future<Either<NetworkError, Budget>> loadBudget() async {
    final uid = _uid;
    final result = await functions.call('budget');
    final failure = result.swap().toOption().toNullable();
    if (failure != null) {
      // Pas de réseau : les derniers chiffres connus. Une vraie erreur du serveur reste une erreur.
      final offline =
          failure.id == NetworkError.networkUnavailableId ||
          failure.id == NetworkError.timeoutId;
      if (uid != null && offline) {
        final cached = cache.getMap(uid, budgetKey);
        if (cached != null) return Right(Budget.fromMap(cached.data));
      }
      return Left(failure);
    }
    final map = result.getOrElse(() => const {});
    if (uid != null) await cache.putJson(uid, budgetKey, map);
    return Right(Budget.fromMap(map));
  }

  @override
  Future<Either<NetworkError, List<Expense>>> loadExpenses() async {
    final uid = _uid;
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
          .collection('expenses')
          .where('uid', isEqualTo: uid)
          .orderBy('spentAt', descending: true)
          .limit(expensesLimit)
          .get()
          .timeout(_timeout);
      final items = <Expense>[
        for (final doc in snapshot.docs)
          ?Expense.fromFirestore(doc.id, doc.data()),
      ];
      await cache.putJson(uid, expensesKey, [
        for (final item in items) item.toJson(),
      ]);
      return Right(items);
    } catch (_) {
      AppLogger.w('Lecture des dépenses impossible, essai avec le cache');
      final cached = cache.getMapList(uid, expensesKey);
      if (cached == null) return Left(NetworkError.unavailable());
      return Right([for (final json in cached.data) Expense.fromJson(json)]);
    }
  }

  @override
  Future<Either<NetworkError, Unit>> addExpense({
    required String label,
    required int amount,
    DateTime? spentOn,
  }) async {
    final result = await functions.call('addExpense', {
      'label': label,
      'amount': amount,
      'spentOn': ?(spentOn == null ? null : _day(spentOn)),
    });
    return result.map((_) => unit);
  }

  @override
  Future<Either<NetworkError, Unit>> deleteExpense(String expenseId) async {
    final result = await functions.call('deleteExpense', {
      'expenseId': expenseId,
    });
    return result.map((_) => unit);
  }

  /// « 2026-12-30 », le format que l'API attend.
  static String _day(DateTime date) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)}';
  }
}

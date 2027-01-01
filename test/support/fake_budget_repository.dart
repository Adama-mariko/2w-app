import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/budget/models/budget.dart';
import 'package:two_w/features/budget/models/expense.dart';
import 'package:two_w/features/budget/repositories/budget_repository.dart';

/// Dépôt de budget de test : on règle les réponses, il garde les appels reçus.
class FakeBudgetRepository implements BudgetRepository {
  Either<NetworkError, Budget> budgetResponse = const Right(Budget());
  Either<NetworkError, List<Expense>> expensesResponse = const Right([]);
  Either<NetworkError, Unit> addResponse = const Right(unit);
  Either<NetworkError, Unit> deleteResponse = const Right(unit);

  final List<({String label, int amount, DateTime? spentOn})> added = [];
  final List<String> deleted = [];
  int loads = 0;

  @override
  Future<Either<NetworkError, Budget>> loadBudget() async {
    loads++;
    return budgetResponse;
  }

  @override
  Future<Either<NetworkError, List<Expense>>> loadExpenses() async =>
      expensesResponse;

  @override
  Future<Either<NetworkError, Unit>> addExpense({
    required String label,
    required int amount,
    DateTime? spentOn,
  }) async {
    added.add((label: label, amount: amount, spentOn: spentOn));
    return addResponse;
  }

  @override
  Future<Either<NetworkError, Unit>> deleteExpense(String expenseId) async {
    deleted.add(expenseId);
    return deleteResponse;
  }
}

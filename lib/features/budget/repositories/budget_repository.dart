import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../models/budget.dart';
import '../models/expense.dart';

abstract class BudgetRepository {
  /// Entrées, dépenses et reste (jour, semaine, mois), calculés par le serveur.
  /// Sans réseau : les derniers chiffres connus.
  Future<Either<NetworkError, Budget>> loadBudget();

  /// Les dépenses notées, de la plus récente à la plus ancienne. Sans réseau : la dernière
  /// liste connue.
  Future<Either<NetworkError, List<Expense>>> loadExpenses();

  /// Note une dépense ([spentOn] : le jour, `null` pour maintenant).
  Future<Either<NetworkError, Unit>> addExpense({
    required String label,
    required int amount,
    DateTime? spentOn,
  });

  Future<Either<NetworkError, Unit>> deleteExpense(String expenseId);
}

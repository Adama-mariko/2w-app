import '../../../core/common/view_models/base_view_model.dart';
import '../models/budget.dart';
import '../models/expense.dart';
import '../repositories/budget_repository.dart';

/// Écran 19 : le tableau de bord (encaissé, dépenses, reste) et le carnet « Mes dépenses ».
/// Les totaux viennent du serveur ; l'app ne fait que choisir la période et filtrer la liste.
class BudgetViewModel extends BaseViewModel {
  BudgetViewModel({required this.repository, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final BudgetRepository repository;
  final DateTime Function() _clock;

  BudgetPeriod _period = BudgetPeriod.day;
  Budget _budget = const Budget();
  List<Expense> _expenses = const [];
  bool _loaded = false;
  bool _failed = false;
  bool _saving = false;
  String? _error;

  DateTime get now => _clock();
  BudgetPeriod get period => _period;
  bool get hasLoaded => _loaded;

  /// Ni les chiffres ni la liste n'ont pu être lus.
  bool get hasFailed => _failed;
  bool get isSaving => _saving;

  /// Le message de la dernière action qui a échoué (ajout, suppression).
  String? get error => _error;

  PeriodFigures get figures => _budget.of(_period);

  /// Les dépenses de la période choisie.
  List<Expense> get expenses {
    final start = periodStart(_period, now);
    return [
      for (final expense in _expenses)
        if (!expense.spentAt.isBefore(start)) expense,
    ];
  }

  void setPeriod(BudgetPeriod value) {
    if (_period == value) return;
    _period = value;
    notifyListeners();
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }

  Future<void> load() async {
    final results = await (
      repository.loadBudget(),
      repository.loadExpenses(),
    ).wait;
    final (budget, expenses) = results;

    var anySuccess = false;
    budget.fold((_) {}, (value) {
      _budget = value;
      anySuccess = true;
    });
    expenses.fold((_) {}, (value) {
      _expenses = value;
      anySuccess = true;
    });
    _failed = !anySuccess && !_loaded;
    _loaded = true;
    notifyListeners();
  }

  /// Note une dépense puis relit tout. Renvoie vrai si elle est enregistrée.
  Future<bool> addExpense({
    required String label,
    required int amount,
    DateTime? spentOn,
  }) async {
    if (_saving) return false;
    _saving = true;
    _error = null;
    notifyListeners();

    final result = await repository.addExpense(
      label: label,
      amount: amount,
      spentOn: spentOn,
    );
    var ok = false;
    result.fold((error) => _error = error.message, (_) => ok = true);
    _saving = false;
    notifyListeners();
    if (ok) await load();
    return ok;
  }

  Future<bool> deleteExpense(Expense expense) async {
    if (_saving) return false;
    _saving = true;
    _error = null;
    notifyListeners();

    final result = await repository.deleteExpense(expense.id);
    var ok = false;
    result.fold((error) => _error = error.message, (_) => ok = true);
    _saving = false;
    notifyListeners();
    if (ok) await load();
    return ok;
  }
}

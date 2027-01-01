import 'package:equatable/equatable.dart';

enum BudgetPeriod { day, week, month }

/// Les chiffres d'une période, tels que l'API les calcule (l'app ne calcule rien).
class PeriodFigures extends Equatable {
  const PeriodFigures({
    this.income = 0,
    this.incomeCount = 0,
    this.expenses = 0,
    this.expensesCount = 0,
    this.remaining = 0,
  });

  /// Encaissé par la boutique.
  final int income;

  /// Nombre de paiements reçus.
  final int incomeCount;

  /// Dépenses notées.
  final int expenses;
  final int expensesCount;

  /// Entrées moins dépenses : peut être négatif.
  final int remaining;

  factory PeriodFigures.fromMap(Map<String, dynamic> map) {
    int number(Object? value) => (value as num?)?.toInt() ?? 0;
    Map<String, dynamic> part(Object? value) =>
        value is Map ? Map<String, dynamic>.from(value) : const {};
    final income = part(map['income']);
    final expenses = part(map['expenses']);
    return PeriodFigures(
      income: number(income['total']),
      incomeCount: number(income['count']),
      expenses: number(expenses['total']),
      expensesCount: number(expenses['count']),
      remaining: number(map['remaining']),
    );
  }

  Map<String, dynamic> toJson() => {
    'income': {'total': income, 'count': incomeCount},
    'expenses': {'total': expenses, 'count': expensesCount},
    'remaining': remaining,
  };

  @override
  List<Object?> get props => [
    income,
    incomeCount,
    expenses,
    expensesCount,
    remaining,
  ];
}

/// Le résultat de la fonction `budget` : jour, semaine et mois.
class Budget extends Equatable {
  const Budget({
    this.today = const PeriodFigures(),
    this.week = const PeriodFigures(),
    this.month = const PeriodFigures(),
  });

  final PeriodFigures today;
  final PeriodFigures week;
  final PeriodFigures month;

  factory Budget.fromMap(Map<String, dynamic> map) {
    PeriodFigures read(String key) {
      final value = map[key];
      return value is Map
          ? PeriodFigures.fromMap(Map<String, dynamic>.from(value))
          : const PeriodFigures();
    }

    return Budget(
      today: read('today'),
      week: read('week'),
      month: read('month'),
    );
  }

  Map<String, dynamic> toJson() => {
    'today': today.toJson(),
    'week': week.toJson(),
    'month': month.toJson(),
  };

  PeriodFigures of(BudgetPeriod period) => switch (period) {
    BudgetPeriod.day => today,
    BudgetPeriod.week => week,
    BudgetPeriod.month => month,
  };

  @override
  List<Object?> get props => [today, week, month];
}

/// Début de la période, à l'heure de Lomé (UTC) : minuit, lundi minuit, ou le 1er du mois.
/// Même règle que l'API, pour que la liste des dépenses colle aux totaux.
DateTime periodStart(BudgetPeriod period, DateTime now) {
  final utc = now.toUtc();
  final midnight = DateTime.utc(utc.year, utc.month, utc.day);
  return switch (period) {
    BudgetPeriod.day => midnight,
    BudgetPeriod.week => midnight.subtract(
      Duration(days: utc.weekday - DateTime.monday),
    ),
    BudgetPeriod.month => DateTime.utc(utc.year, utc.month),
  };
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/utils/date_format.dart';
import 'package:two_w/features/budget/models/budget.dart';
import 'package:two_w/features/budget/models/expense.dart';
import 'package:two_w/features/budget/repositories/budget_repository_impl.dart';
import 'package:two_w/features/budget/view/budget_view.dart';
import 'package:two_w/features/budget/view_model/budget_view_model.dart';

import '../../support/fake_budget_repository.dart';
import '../../support/pay_test_app.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

class _MockFirestore extends Mock implements FirebaseFirestore {}

/// Cache en mémoire.
class _MemoryCache extends Mock implements LocalCache {
  final Map<String, Object> store = {};

  @override
  Future<void> putJson(String uid, String key, Object json) async =>
      store['$uid/$key'] = json;

  @override
  CachedValue<Map<String, dynamic>>? getMap(String uid, String key) {
    final value = store['$uid/$key'];
    if (value is! Map) return null;
    return CachedValue(Map<String, dynamic>.from(value), DateTime.utc(2026));
  }

  @override
  CachedValue<List<Map<String, dynamic>>>? getMapList(String uid, String key) {
    final value = store['$uid/$key'];
    if (value is! List) return null;
    return CachedValue(
      value.map((e) => Map<String, dynamic>.from(e as Map)).toList(),
      DateTime.utc(2026),
    );
  }
}

// Lundi 21 décembre 2026, 12 h (heure de Lomé).
final _now = DateTime.utc(2026, 12, 21, 12);
const _nbsp = '\u00A0';

Map<String, dynamic> _budgetMap() => {
  'today': {
    'income': {'count': 12, 'total': 47500},
    'expenses': {'count': 2, 'total': 23000},
    'remaining': 24500,
  },
  'week': {
    'income': {'count': 20, 'total': 90000},
    'expenses': {'count': 3, 'total': 100000},
    'remaining': -10000,
  },
  'month': {
    'income': {'count': 1, 'total': 5000},
    'expenses': {'count': 0, 'total': 0},
    'remaining': 5000,
  },
};

Expense exp(String id, String label, int amount, DateTime at) =>
    Expense(id: id, label: label, amount: amount, spentAt: at);

void main() {
  group('Modèles et dates', () {
    test('Budget lit la réponse de l\'API', () {
      final budget = Budget.fromMap(_budgetMap());

      expect(budget.today.income, 47500);
      expect(budget.today.incomeCount, 12);
      expect(budget.today.expenses, 23000);
      expect(budget.today.remaining, 24500);
      expect(budget.week.remaining, -10000);
      expect(budget.of(BudgetPeriod.month).income, 5000);
    });

    test('une réponse vide ou abîmée donne des zéros', () {
      expect(Budget.fromMap({}), const Budget());
      expect(Budget.fromMap({'today': 'x'}).today, const PeriodFigures());
    });

    test('le JSON du cache se relit à l\'identique', () {
      final budget = Budget.fromMap(_budgetMap());
      expect(Budget.fromMap(budget.toJson()), budget);
    });

    test('début de période : minuit, lundi, 1er du mois', () {
      expect(periodStart(BudgetPeriod.day, _now), DateTime.utc(2026, 12, 21));
      expect(
        periodStart(BudgetPeriod.week, DateTime.utc(2026, 12, 24, 9)),
        DateTime.utc(2026, 12, 21),
      );
      expect(
        periodStart(BudgetPeriod.week, DateTime.utc(2026, 12, 27, 23)),
        DateTime.utc(2026, 12, 21),
      );
      expect(periodStart(BudgetPeriod.month, _now), DateTime.utc(2026, 12));
    });

    test('Expense : Firestore et JSON', () {
      final e = Expense.fromFirestore('e1', {
        'label': 'Transport',
        'amount': 3000,
        'spentAt': Timestamp.fromDate(DateTime.utc(2026, 12, 21, 8)),
      })!;

      expect(e.label, 'Transport');
      expect(Expense.fromJson(e.toJson()), e);
      expect(Expense.fromFirestore('x', {'label': 'a'}), isNull);
    });

    test('jour d\'une dépense', () {
      expect(formatDayLabel(_now, now: _now), "Aujourd'hui");
      expect(formatDayLabel(DateTime.utc(2026, 12, 20), now: _now), 'Hier');
      expect(formatDayLabel(DateTime.utc(2026, 12, 3), now: _now), '3 déc.');
      expect(
        formatDayLabel(DateTime.utc(2025, 12, 3), now: _now),
        '3 déc. 2025',
      );
    });
  });

  group('BudgetRepositoryImpl', () {
    late _MockFunctions functions;
    late _MemoryCache cache;
    late MockFirebaseAuth auth;
    late FakeFirebaseFirestore firestore;

    setUp(() async {
      functions = _MockFunctions();
      cache = _MemoryCache();
      firestore = FakeFirebaseFirestore();
      auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
      await auth.signInWithCustomToken('x');
    });

    BudgetRepositoryImpl build([FirebaseFirestore? store]) =>
        BudgetRepositoryImpl(
          functions: functions,
          auth: auth,
          firestore: store ?? firestore,
          cache: cache,
        );

    test('loadBudget lit l\'API et garde le résultat en cache', () async {
      when(
        () => functions.call('budget'),
      ).thenAnswer((_) async => Right(_budgetMap()));

      final budget = (await build().loadBudget()).getOrElse(
        () => const Budget(),
      );

      expect(budget.today.income, 47500);
      expect(cache.store['u1/budget'], isNotNull);
    });

    test('loadBudget hors ligne : derniers chiffres connus', () async {
      when(
        () => functions.call('budget'),
      ).thenAnswer((_) async => Right(_budgetMap()));
      await build().loadBudget();
      when(
        () => functions.call('budget'),
      ).thenAnswer((_) async => Left(NetworkError.unavailable()));

      final budget = (await build().loadBudget()).getOrElse(
        () => const Budget(),
      );

      expect(budget.today.income, 47500);
    });

    test('loadBudget hors ligne sans cache : erreur', () async {
      when(
        () => functions.call('budget'),
      ).thenAnswer((_) async => Left(NetworkError.unavailable()));

      expect((await build().loadBudget()).isLeft(), isTrue);
    });

    test(
      'une vraie erreur du serveur n\'est pas masquée par le cache',
      () async {
        when(
          () => functions.call('budget'),
        ).thenAnswer((_) async => Right(_budgetMap()));
        await build().loadBudget();
        when(() => functions.call('budget')).thenAnswer(
          (_) async => const Left(
            NetworkError(id: 'permission-denied', message: 'Non.'),
          ),
        );

        expect((await build().loadBudget()).isLeft(), isTrue);
      },
    );

    Future<void> addDoc(
      String id,
      String uid,
      DateTime at, {
      int amount = 1000,
    }) => firestore.collection('expenses').doc(id).set({
      'uid': uid,
      'label': 'Dépense $id',
      'amount': amount,
      'spentAt': Timestamp.fromDate(at),
    });

    test(
      'loadExpenses : seulement les miennes, plus récentes d\'abord',
      () async {
        await addDoc('a', 'u1', DateTime.utc(2026, 12, 1));
        await addDoc('b', 'u1', DateTime.utc(2026, 12, 20));
        await addDoc('c', 'autre', DateTime.utc(2026, 12, 21));

        final items = (await build().loadExpenses()).getOrElse(() => []);

        expect(items.map((e) => e.id), ['b', 'a']);
        expect(cache.store['u1/expenses'], isNotNull);
      },
    );

    test('loadExpenses hors ligne : relit le cache, sinon erreur', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('expenses'),
      ).thenThrow(Exception('hors ligne'));
      expect((await build(failing).loadExpenses()).isLeft(), isTrue);

      await addDoc('a', 'u1', DateTime.utc(2026, 12, 1));
      await build().loadExpenses();
      final items = (await build(failing).loadExpenses()).getOrElse(() => []);
      expect(items.map((e) => e.id), ['a']);
    });

    test('addExpense envoie le jour au format attendu, ou rien', () async {
      when(
        () => functions.call('addExpense', any()),
      ).thenAnswer((_) async => const Right({'expenseId': 'x'}));

      await build().addExpense(label: 'Transport', amount: 3000);
      await build().addExpense(
        label: 'Loyer',
        amount: 5,
        spentOn: DateTime.utc(2026, 3, 4),
      );

      verify(
        () => functions.call('addExpense', {
          'label': 'Transport',
          'amount': 3000,
        }),
      ).called(1);
      verify(
        () => functions.call('addExpense', {
          'label': 'Loyer',
          'amount': 5,
          'spentOn': '2026-03-04',
        }),
      ).called(1);
    });

    test('deleteExpense appelle la fonction', () async {
      when(
        () => functions.call('deleteExpense', any()),
      ).thenAnswer((_) async => const Right({'ok': true}));

      final result = await build().deleteExpense('e1');

      expect(result.isRight(), isTrue);
      verify(
        () => functions.call('deleteExpense', {'expenseId': 'e1'}),
      ).called(1);
    });
  });

  group('BudgetViewModel', () {
    late FakeBudgetRepository repo;
    setUp(() {
      repo = FakeBudgetRepository()
        ..budgetResponse = Right(Budget.fromMap(_budgetMap()))
        ..expensesResponse = Right([
          exp(
            'a',
            'Achat de marchandise',
            20000,
            DateTime.utc(2026, 12, 21, 9),
          ),
          exp('b', 'Transport', 3000, DateTime.utc(2026, 12, 21, 8)),
          exp('c', 'Loyer', 50000, DateTime.utc(2026, 12, 18)),
          exp('d', 'Ancien', 1000, DateTime.utc(2026, 11, 30)),
        ]);
    });

    BudgetViewModel build() =>
        BudgetViewModel(repository: repo, clock: () => _now);

    test('la liste suit la période choisie', () async {
      final vm = build();
      await vm.load();

      expect(vm.expenses.map((e) => e.id), ['a', 'b']);
      vm.setPeriod(BudgetPeriod.week);
      expect(vm.expenses.map((e) => e.id), ['a', 'b']);
      vm.setPeriod(BudgetPeriod.month);
      expect(vm.expenses.map((e) => e.id), ['a', 'b', 'c']);
      expect(vm.figures.income, 5000);
    });

    test(
      'un échec total donne l\'écran d\'erreur, un échec partiel non',
      () async {
        repo.budgetResponse = Left(NetworkError.unavailable());
        repo.expensesResponse = Left(NetworkError.unavailable());
        final vm = build();
        await vm.load();
        expect(vm.hasFailed, isTrue);

        repo.expensesResponse = const Right([]);
        final vm2 = build();
        await vm2.load();
        expect(vm2.hasFailed, isFalse);
      },
    );

    test('ajouter relit tout, et une seule fois à la fois', () async {
      final vm = build();
      await vm.load();
      final loads = repo.loads;

      final results = await Future.wait([
        vm.addExpense(label: 'Taxi', amount: 1500),
        vm.addExpense(label: 'Taxi', amount: 1500),
      ]);

      expect(results, [true, false]);
      expect(repo.added, hasLength(1));
      expect(repo.loads, loads + 1);
    });

    test('un refus de l\'API garde son message et ne relit pas', () async {
      repo.addResponse = const Left(
        NetworkError(
          id: 'expense_limit_reached',
          message: 'Vous avez atteint 1000 dépenses.',
        ),
      );
      final vm = build();
      await vm.load();
      final loads = repo.loads;

      final ok = await vm.addExpense(label: 'Taxi', amount: 1);

      expect(ok, isFalse);
      expect(vm.error, 'Vous avez atteint 1000 dépenses.');
      expect(repo.loads, loads);
      vm.clearError();
      expect(vm.error, isNull);
    });

    test('supprimer appelle l\'API avec l\'identifiant', () async {
      final vm = build();
      await vm.load();

      await vm.deleteExpense(vm.expenses.first);

      expect(repo.deleted, ['a']);
    });
  });

  group('Écran 19 · Budget', () {
    late FakeBudgetRepository repo;
    setUp(() {
      repo = FakeBudgetRepository()
        ..budgetResponse = Right(Budget.fromMap(_budgetMap()))
        ..expensesResponse = Right([
          exp(
            'a',
            'Achat de marchandise',
            20000,
            DateTime.utc(2026, 12, 21, 9),
          ),
          exp('b', 'Transport', 3000, DateTime.utc(2026, 12, 21, 8)),
        ]);
    });

    Future<void> show(WidgetTester tester, {Size? size}) => pumpPayApp(
      tester,
      BudgetView(
        viewModel: BudgetViewModel(repository: repo, clock: () => _now),
      ),
      targets: [Routes.home],
      size: size ?? const Size(480, 1800),
    );

    testWidgets('carte noire, entrées / dépenses / reste et liste', (
      tester,
    ) async {
      await show(tester);

      expect(find.text('Budget'), findsOneWidget);
      expect(find.text("Encaissé aujourd'hui"), findsOneWidget);
      expect(find.textContaining('47${_nbsp}500'), findsWidgets);
      expect(find.text('12 paiements reçus'), findsOneWidget);
      expect(find.text('47${_nbsp}500${_nbsp}F'), findsOneWidget);
      expect(find.text('23${_nbsp}000${_nbsp}F'), findsOneWidget);
      expect(find.text('24${_nbsp}500${_nbsp}F'), findsOneWidget);
      expect(find.text('Achat de marchandise'), findsOneWidget);
      expect(find.text('−${_nbsp}20${_nbsp}000${_nbsp}F'), findsOneWidget);
      expect(find.text("Aujourd'hui"), findsNWidgets(2));
      expect(
        find.text(
          'Les dépenses sont des notes : elles ne modifient pas le solde 2W.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Semaine : le reste négatif est en rouge avec un moins', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('period_week')));
      await tester.pumpAndSettle();

      expect(find.text('Encaissé cette semaine'), findsOneWidget);
      expect(find.text('−${_nbsp}10${_nbsp}000${_nbsp}F'), findsOneWidget);
    });

    testWidgets('Mois : un seul paiement au singulier', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('period_month')));
      await tester.pumpAndSettle();

      expect(find.text('Encaissé ce mois-ci'), findsOneWidget);
      expect(find.text('1 paiement reçu'), findsOneWidget);
    });

    testWidgets('aucune dépense : message', (tester) async {
      repo.expensesResponse = const Right([]);
      await show(tester);

      expect(find.byKey(const ValueKey('no_expenses')), findsOneWidget);
    });

    testWidgets('ajouter une dépense', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('add_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('expense_label')),
        'Taxi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('expense_amount')),
        '1500',
      );
      await tester.tap(find.byKey(const ValueKey('expense_save')));
      await tester.pumpAndSettle();

      expect(repo.added.single.label, 'Taxi');
      expect(repo.added.single.amount, 1500);
      expect(repo.added.single.spentOn, isNull);
      expect(find.text('Dépense ajoutée.'), findsOneWidget);
    });

    testWidgets('le lien « + Ajouter » ouvre aussi le formulaire', (
      tester,
    ) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('add_link')));
      await tester.pumpAndSettle();

      expect(find.text('Ajouter une dépense'), findsOneWidget);
    });

    testWidgets('formulaire : nom ou montant invalide', (tester) async {
      await show(tester);
      await tester.tap(find.byKey(const ValueKey('add_fab')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('expense_save')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('expense_error')), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('expense_label')),
        'Taxi',
      );
      await tester.enterText(find.byKey(const ValueKey('expense_amount')), '0');
      await tester.tap(find.byKey(const ValueKey('expense_save')));
      await tester.pumpAndSettle();

      expect(find.text('Entrez un montant supérieur à 0.'), findsOneWidget);
      expect(repo.added, isEmpty);
    });

    testWidgets('refus de l\'API : le message reste dans le formulaire', (
      tester,
    ) async {
      repo.addResponse = const Left(
        NetworkError(
          id: 'expense_limit_reached',
          message: 'Vous avez atteint 1000 dépenses.',
        ),
      );
      await show(tester);
      await tester.tap(find.byKey(const ValueKey('add_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('expense_label')),
        'Taxi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('expense_amount')),
        '10',
      );

      await tester.tap(find.byKey(const ValueKey('expense_save')));
      await tester.pumpAndSettle();

      expect(find.text('Vous avez atteint 1000 dépenses.'), findsOneWidget);
    });

    testWidgets('supprimer : confirmation puis appel', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('delete_b')));
      await tester.pumpAndSettle();
      expect(find.text('Supprimer cette dépense ?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('delete_confirm')));
      await tester.pumpAndSettle();

      expect(repo.deleted, ['b']);
    });

    testWidgets('supprimer puis annuler ne supprime rien', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('delete_b')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('delete_cancel')));
      await tester.pumpAndSettle();

      expect(repo.deleted, isEmpty);
    });

    testWidgets('sans réseau ni cache : message d\'erreur, pas de bouton +', (
      tester,
    ) async {
      repo.budgetResponse = Left(NetworkError.unavailable());
      repo.expensesResponse = Left(NetworkError.unavailable());
      await show(tester);

      expect(find.byKey(const ValueKey('budget_error')), findsOneWidget);
      expect(find.byKey(const ValueKey('add_fab')), findsNothing);
    });

    testWidgets('320 px avec de gros montants : aucun débordement', (
      tester,
    ) async {
      repo.budgetResponse = const Right(
        Budget(
          today: PeriodFigures(
            income: 999999999,
            incomeCount: 1234,
            expenses: 888888888,
            remaining: -5,
          ),
        ),
      );
      repo.expensesResponse = Right([
        exp(
          'a',
          'Une dépense au nom vraiment très très très long',
          99999999,
          DateTime.utc(2026, 12, 21, 9),
        ),
      ]);
      await show(tester, size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });
}

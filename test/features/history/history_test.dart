import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/utils/date_format.dart';
import 'package:two_w/features/history/models/transaction_detail.dart';
import 'package:two_w/features/history/repositories/history_repository_impl.dart';
import 'package:two_w/features/history/services/transaction_receipt_pdf.dart';
import 'package:two_w/features/history/view/history_view.dart';
import 'package:two_w/features/history/view/transaction_detail_view.dart';
import 'package:two_w/features/history/view_model/history_view_model.dart';
import 'package:two_w/features/home/models/transaction_item.dart';

import '../../support/fake_history_repository.dart';
import '../../support/pay_test_app.dart';

class _MockCache extends Mock implements LocalCache {}

class _MockFirestore extends Mock implements FirebaseFirestore {}

final _now = DateTime.utc(2026, 12, 21, 12);
const _nbsp = '\u00A0';

TransactionItem tx(
  String id, {
  required DateTime at,
  bool credit = true,
  int amount = 5000,
  String title = 'Kofi Mensah',
  String reference = 'TX8F3A21',
  TransactionKind kind = TransactionKind.qrPayment,
  String phone = '',
  String code = '',
  int? balanceAfter,
}) => TransactionItem(
  id: id,
  kind: kind,
  direction: credit ? TransactionDirection.credit : TransactionDirection.debit,
  amount: amount,
  title: title,
  reference: reference,
  createdAt: at,
  otherPhone: phone,
  merchantCode: code,
  balanceAfter: balanceAfter,
);

void main() {
  group('Dates', () {
    test('titres de groupe', () {
      expect(
        formatDayHeader(DateTime.utc(2026, 12, 21, 8), now: _now),
        "AUJOURD'HUI",
      );
      expect(
        formatDayHeader(DateTime.utc(2026, 12, 20, 23), now: _now),
        'HIER',
      );
      expect(formatDayHeader(DateTime.utc(2026, 12, 15), now: _now), '15 DÉC.');
      expect(
        formatDayHeader(DateTime.utc(2025, 12, 15), now: _now),
        '15 DÉC. 2025',
      );
    });

    test('heure et même jour', () {
      expect(formatTime(DateTime.utc(2026, 1, 1, 9, 5)), '09:05');
      expect(
        isSameDay(DateTime.utc(2026, 1, 1, 0), DateTime.utc(2026, 1, 1, 23)),
        isTrue,
      );
      expect(
        isSameDay(DateTime.utc(2026, 1, 1, 23), DateTime.utc(2026, 1, 2, 0)),
        isFalse,
      );
    });
  });

  group('TransactionItem : détail', () {
    Map<String, dynamic> doc() => {
      'type': 'qr_payment',
      'amount': 5000,
      'fee': 0,
      'payerUid': 'c1',
      'payerName': 'Kofi Mensah',
      'payerPhone': '+22890123456',
      'merchantUid': 'm1',
      'merchantName': 'Chez Mama Afi',
      'merchantCode': '2W-WW001',
      'reference': 'TX8F3A21',
      'payerBalanceAfter': 1000,
      'merchantBalanceAfter': 52500,
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 21, 10, 42)),
    };

    test('le marchand voit le numéro du client et son propre solde', () {
      final item = TransactionItem.fromFirestore('t', doc(), uid: 'm1')!;

      expect(item.otherPhone, '+22890123456');
      expect(item.balanceAfter, 52500);
    });

    test('le client ne reçoit pas de numéro et voit son solde', () {
      final item = TransactionItem.fromFirestore('t', doc(), uid: 'c1')!;

      expect(item.otherPhone, '');
      expect(item.balanceAfter, 1000);
      expect(item.merchantCode, '2W-WW001');
    });

    test('recharge : solde après lu sur le destinataire', () {
      final item = TransactionItem.fromFirestore('t', {
        'type': 'topup',
        'amount': 25000,
        'recipientUid': 'c1',
        'recipientBalanceAfter': 25000,
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 15, 9)),
      }, uid: 'c1')!;

      expect(item.balanceAfter, 25000);
      expect(item.headline, 'Recharge World-Wallet');
    });

    test(
      'le JSON du cache garde les nouveaux champs, les anciens restent lisibles',
      () {
        final item = tx(
          'a',
          at: _now,
          phone: '+22890123456',
          code: '2W-WW001',
          balanceAfter: 9,
        );
        expect(TransactionItem.fromJson(item.toJson()), item);

        final old = TransactionItem.fromJson({'id': 'x', 'amount': 1});
        expect(old.fee, 0);
        expect(old.balanceAfter, isNull);
      },
    );

    test('lignes du détail : reçu par le marchand (écran 16)', () {
      final lines = tx(
        'a',
        at: DateTime.utc(2026, 12, 21, 10, 42),
        phone: '+22890123456',
        balanceAfter: 52500,
      ).detailLines.map((l) => '${l.label}=${l.value}').toList();

      expect(lines, [
        'Date et heure=21/12/2026 · 10:42',
        'Type=Paiement QR code',
        'Référence=TX8F3A21',
        'Frais=0${_nbsp}FCFA',
        'Payé par=+228 90 12 34 56',
        'Client=Kofi Mensah',
        'Solde après=52${_nbsp}500${_nbsp}FCFA',
      ]);
    });

    test('lignes du détail : paiement fait par le client', () {
      final lines = tx(
        'a',
        at: _now,
        credit: false,
        title: 'Chez Mama Afi',
        code: '2W-WW001',
      ).detailLines.map((l) => l.label).toList();

      expect(lines, containsAll(['Payé à', 'ID marchand']));
      expect(lines, isNot(contains('Client')));
      expect(lines, isNot(contains('Solde après')));
    });
  });

  group('HistoryRepositoryImpl', () {
    late FakeFirebaseFirestore firestore;
    late MockFirebaseAuth auth;
    late _MockCache cache;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      auth = MockFirebaseAuth(mockUser: MockUser(uid: 'c1'));
      await auth.signInWithCustomToken('x');
      cache = _MockCache();
      when(() => cache.putJson(any(), any(), any())).thenAnswer((_) async {});
      when(() => cache.getMapList(any(), any())).thenReturn(null);
    });

    Future<void> add(
      String id,
      DateTime at, {
      String status = 'success',
      String payer = 'c1',
      String merchant = 'm1',
    }) => firestore.collection('transactions').doc(id).set({
      'type': 'qr_payment',
      'status': status,
      'amount': 1000,
      'payerUid': payer,
      'payerName': 'Kofi',
      'merchantUid': merchant,
      'merchantName': 'Chez Mama Afi',
      'participants': [payer, merchant],
      'createdAt': Timestamp.fromDate(at),
    });

    HistoryRepositoryImpl build([FirebaseFirestore? store]) =>
        HistoryRepositoryImpl(
          auth: auth,
          firestore: store ?? firestore,
          cache: cache,
        );

    test(
      'rend les opérations réussies de l\'utilisateur, plus récentes d\'abord',
      () async {
        await add('old', DateTime.utc(2026, 12, 1));
        await add('new', DateTime.utc(2026, 12, 20));
        await add('refused', DateTime.utc(2026, 12, 25), status: 'refused');
        await add(
          'other',
          DateTime.utc(2026, 12, 26),
          payer: 'x',
          merchant: 'y',
        );

        final items = (await build().loadTransactions()).getOrElse(() => []);

        expect(items.map((i) => i.id), ['new', 'old']);
        verify(() => cache.putJson('c1', 'history', any())).called(1);
      },
    );

    test('respecte la limite demandée', () async {
      for (var i = 1; i <= 5; i++) {
        await add('t$i', DateTime.utc(2026, 12, i));
      }

      final items = (await build().loadTransactions(
        limit: 2,
      )).getOrElse(() => []);

      expect(items.map((i) => i.id), ['t5', 't4']);
    });

    test('hors ligne : relit le cache', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('transactions'),
      ).thenThrow(Exception('hors ligne'));
      final cached = tx('c', at: DateTime.utc(2026, 12, 1));
      when(
        () => cache.getMapList('c1', 'history'),
      ).thenReturn(CachedValue([cached.toJson()], DateTime.utc(2026)));

      final items = (await build(
        failing,
      ).loadTransactions()).getOrElse(() => []);

      expect(items, [cached]);
    });

    test('hors ligne sans cache : erreur', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('transactions'),
      ).thenThrow(Exception('hors ligne'));

      expect((await build(failing).loadTransactions()).isLeft(), isTrue);
    });

    test('sans session : erreur, rien n\'est lu', () async {
      await auth.signOut();

      final result = await build().loadTransactions();

      expect(
        result.swap().getOrElse(() => NetworkError.unavailable()).id,
        'unauthenticated',
      );
    });
  });

  group('HistoryViewModel', () {
    late FakeHistoryRepository repo;
    setUp(() {
      repo = FakeHistoryRepository()
        ..all = [
          tx('a', at: DateTime.utc(2026, 12, 21, 10, 42)),
          tx(
            'b',
            at: DateTime.utc(2026, 12, 21, 10, 15),
            amount: 12000,
            title: 'Afiwa Dossou',
          ),
          tx(
            'c',
            at: DateTime.utc(2026, 12, 20, 17, 5),
            credit: false,
            amount: 2500,
            title: 'Chez Mama Afi',
            reference: 'REF-MAMA',
          ),
          tx(
            'd',
            at: DateTime.utc(2026, 12, 15, 9),
            amount: 25000,
            title: 'World-Wallet',
            kind: TransactionKind.topUp,
          ),
        ];
    });

    HistoryViewModel build() =>
        HistoryViewModel(history: repo, clock: () => _now);

    test('regroupe par jour', () async {
      final vm = build();
      await vm.load();

      expect(vm.groups.map((g) => g.title), ["AUJOURD'HUI", 'HIER', '15 DÉC.']);
      expect(vm.groups.first.items.map((i) => i.id), ['a', 'b']);
    });

    test('filtres crédits et débits', () async {
      final vm = build();
      await vm.load();

      vm.setFilter(HistoryFilter.debits);
      expect(vm.visible.map((i) => i.id), ['c']);
      vm.setFilter(HistoryFilter.credits);
      expect(vm.visible.map((i) => i.id), ['a', 'b', 'd']);
      vm.setFilter(HistoryFilter.all);
      expect(vm.visible, hasLength(4));
    });

    test('recherche par nom, référence, type et montant', () async {
      final vm = build();
      await vm.load();

      vm.setQuery('afiwa');
      expect(vm.visible.map((i) => i.id), ['b']);
      vm.setQuery('ref-mama');
      expect(vm.visible.map((i) => i.id), ['c']);
      vm.setQuery('recharge');
      expect(vm.visible.map((i) => i.id), ['d']);
      vm.setQuery('12 000');
      expect(vm.visible.map((i) => i.id), ['b']);
      vm.setQuery('zzz');
      expect(vm.noResult, isTrue);
      expect(vm.isEmpty, isFalse);
    });

    test('compte sans opération : écran vide', () async {
      repo.all = [];
      final vm = build();
      await vm.load();

      expect(vm.isEmpty, isTrue);
      expect(vm.canLoadMore, isFalse);
      expect(vm.groups, isEmpty);
    });

    test(
      'échec sans données : erreur, une relecture réussie la corrige',
      () async {
        repo.failure = NetworkError.unavailable();
        final vm = build();
        await vm.load();
        expect(vm.hasFailed, isTrue);
        expect(vm.isEmpty, isFalse);

        repo.failure = null;
        await vm.load();
        expect(vm.hasFailed, isFalse);
      },
    );

    test('un échec de relecture garde la liste déjà affichée', () async {
      final vm = build();
      await vm.load();

      repo.failure = NetworkError.unavailable();
      await vm.load();

      expect(vm.hasFailed, isFalse);
      expect(vm.visible, hasLength(4));
    });

    test('« voir les plus anciennes » agrandit la page', () async {
      repo.all = [
        for (var i = 0; i < 120; i++)
          tx(
            't$i',
            at: DateTime.utc(2026, 12, 1).add(Duration(minutes: 120 - i)),
          ),
      ];
      final vm = build();
      await vm.load();
      expect(vm.visible, hasLength(50));
      expect(vm.canLoadMore, isTrue);

      await vm.loadMore();
      expect(vm.visible, hasLength(100));
      await vm.loadMore();
      expect(vm.visible, hasLength(120));
      expect(vm.canLoadMore, isFalse);
      expect(repo.limits, [50, 100, 150]);

      await vm.load();
      expect(repo.limits.last, 50);
    });
  });

  group('Écran 15 · Historique', () {
    late FakeHistoryRepository repo;

    setUp(() {
      repo = FakeHistoryRepository()
        ..all = [
          tx('a', at: DateTime.utc(2026, 12, 21, 10, 42)),
          tx(
            'c',
            at: DateTime.utc(2026, 12, 20, 17, 5),
            credit: false,
            amount: 2500,
            title: 'Chez Mama Afi',
          ),
        ];
    });

    HistoryView view() => HistoryView(
      viewModel: HistoryViewModel(history: repo, clock: () => _now),
    );

    Future<RouteLog> show(WidgetTester tester) =>
        pumpPayApp(tester, view(), targets: [Routes.transactionDetail]);

    testWidgets('groupes par jour, montants signés et heures', (tester) async {
      await show(tester);

      expect(find.text("AUJOURD'HUI"), findsOneWidget);
      expect(find.text('HIER'), findsOneWidget);
      expect(find.text('Kofi Mensah'), findsOneWidget);
      expect(find.text('Paiement reçu · 10:42'), findsOneWidget);
      expect(find.text('Paiement QR · 17:05'), findsOneWidget);
      expect(find.text('+${_nbsp}5${_nbsp}000${_nbsp}F'), findsOneWidget);
      expect(find.text('−${_nbsp}2${_nbsp}500${_nbsp}F'), findsOneWidget);
    });

    testWidgets('les filtres Crédits et Débits', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('filter_debits')));
      await tester.pumpAndSettle();
      expect(find.text('Chez Mama Afi'), findsOneWidget);
      expect(find.text('Kofi Mensah'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('filter_credits')));
      await tester.pumpAndSettle();
      expect(find.text('Kofi Mensah'), findsOneWidget);
      expect(find.text('Chez Mama Afi'), findsNothing);
    });

    testWidgets('la recherche filtre, et la fermer remet tout', (tester) async {
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('search_toggle')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('history_search')),
        'mama',
      );
      await tester.pumpAndSettle();
      expect(find.text('Kofi Mensah'), findsNothing);
      expect(find.text('Chez Mama Afi'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('history_search')),
        'zzz',
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('history_no_result')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('search_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Kofi Mensah'), findsOneWidget);
      expect(find.text('Chez Mama Afi'), findsOneWidget);
    });

    testWidgets('toucher une ligne ouvre le détail avec l\'opération', (
      tester,
    ) async {
      final log = await show(tester);

      await tester.tap(find.text('Kofi Mensah'));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.transactionDetail]);
      expect(
        (log.arguments[Routes.transactionDetail] as TransactionItem).id,
        'a',
      );
    });

    testWidgets('38 · historique vide', (tester) async {
      repo.all = [];
      await show(tester);

      expect(find.text("Aucune transaction pour l'instant"), findsOneWidget);
      expect(
        find.text('Vos paiements et recharges apparaîtront ici.'),
        findsOneWidget,
      );
      expect(find.text('Tout'), findsOneWidget);
      expect(find.text('Crédits'), findsOneWidget);
      expect(find.text('Débits'), findsOneWidget);
    });

    testWidgets('sans réseau ni cache : message d\'erreur', (tester) async {
      repo.failure = NetworkError.unavailable();
      await show(tester);

      expect(find.byKey(const ValueKey('history_error')), findsOneWidget);
    });

    testWidgets('« Voir les plus anciennes » charge la suite', (tester) async {
      repo.all = [
        for (var i = 0; i < 60; i++)
          tx(
            't$i',
            at: DateTime.utc(2026, 12, 21, 10).subtract(Duration(minutes: i)),
          ),
      ];
      await show(tester);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('load_more')),
        500,
        scrollable: find.byType(Scrollable).last,
      );

      await tester.tap(find.byKey(const ValueKey('load_more')));
      await tester.pumpAndSettle();

      expect(repo.limits, [50, 100]);
      expect(find.byKey(const ValueKey('load_more')), findsNothing);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      repo.all = [
        tx(
          'a',
          at: DateTime.utc(2026, 12, 21, 10),
          title: 'Un nom de boutique vraiment très très long',
          amount: 99999999,
        ),
      ];
      await pumpPayApp(tester, view(), size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });

  group('Écran 16 · Détail', () {
    testWidgets('paiement reçu : montant vert, lignes et boutons', (
      tester,
    ) async {
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx(
            'a',
            at: DateTime.utc(2026, 12, 21, 10, 42),
            phone: '+22890123456',
            balanceAfter: 52500,
          ),
        ),
        size: const Size(480, 2000),
      );

      expect(find.text('+${_nbsp}5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Réussie'), findsOneWidget);
      expect(find.text('Paiement reçu par QR code'), findsOneWidget);
      expect(find.text('21/12/2026 · 10:42'), findsOneWidget);
      expect(find.text('TX8F3A21'), findsOneWidget);
      expect(find.text('+228 90 12 34 56'), findsOneWidget);
      expect(find.text('52${_nbsp}500${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Télécharger le reçu'), findsOneWidget);
      expect(find.text('Signaler un problème'), findsOneWidget);
    });

    testWidgets('paiement fait : montant rouge avec le signe moins', (
      tester,
    ) async {
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx(
            'a',
            at: _now,
            credit: false,
            title: 'Chez Mama Afi',
            code: '2W-WW001',
          ),
        ),
      );

      expect(find.text('−${_nbsp}5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Paiement par QR code'), findsOneWidget);
      expect(find.text('2W-WW001'), findsOneWidget);
    });

    testWidgets('« Télécharger le reçu » partage cette opération', (
      tester,
    ) async {
      final shared = <String>[];
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx('a', at: _now),
          shareReceipt: (item) async => shared.add(item.id),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('download_receipt')));
      await tester.pumpAndSettle();

      expect(shared, ['a']);
    });

    testWidgets('échec du reçu : message', (tester) async {
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx('a', at: _now),
          shareReceipt: (_) async => throw Exception('boom'),
        ),
      );

      await tester.tap(find.byKey(const ValueKey('download_icon')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('detail_error')), findsOneWidget);
    });

    testWidgets('« Signaler un problème » écrit un message avec la référence', (
      tester,
    ) async {
      String? sent;
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx('a', at: _now),
          reportProblem: (m) async {
            sent = m;
            return true;
          },
        ),
      );

      await tester.tap(find.byKey(const ValueKey('report_problem')));
      await tester.pumpAndSettle();

      expect(sent, contains('TX8F3A21'));
      expect(find.byKey(const ValueKey('detail_error')), findsNothing);
    });

    testWidgets('WhatsApp introuvable : message', (tester) async {
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx('a', at: _now),
          reportProblem: (_) async => false,
        ),
      );

      await tester.tap(find.byKey(const ValueKey('report_problem')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('detail_error')), findsOneWidget);
    });

    testWidgets('320 px : aucun débordement', (tester) async {
      await pumpPayApp(
        tester,
        TransactionDetailView(
          item: tx(
            'a',
            at: _now,
            amount: 99999999,
            title: 'Un nom de boutique vraiment très très long',
            phone: '+22890123456',
            balanceAfter: 123456789,
          ),
        ),
        size: const Size(480, 854),
      );

      expect(tester.takeException(), isNull);
    });

    test('le reçu PDF se génère', () async {
      final pdf = await buildTransactionReceiptPdf(
        tx('a', at: _now, phone: '+22890123456', balanceAfter: 5),
      );

      expect(String.fromCharCodes(pdf.take(4)), '%PDF');
    });
  });
}

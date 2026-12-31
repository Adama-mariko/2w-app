import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/models/transaction_item.dart';
import 'package:two_w/features/home/repositories/home_repository_impl.dart';

class _MockCache extends Mock implements LocalCache {}

class _MockFirestore extends Mock implements FirebaseFirestore {}

void main() {
  late FakeFirebaseFirestore firestore;
  late MockFirebaseAuth auth;
  late _MockCache cache;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() async {
    firestore = FakeFirebaseFirestore();
    auth = MockFirebaseAuth(mockUser: MockUser(uid: 'client1'));
    await auth.signInWithCustomToken('x');
    cache = _MockCache();
    when(() => cache.putJson(any(), any(), any())).thenAnswer((_) async {});
    when(() => cache.getMap(any(), any())).thenReturn(null);
    when(() => cache.getMapList(any(), any())).thenReturn(null);
  });

  HomeRepositoryImpl build({FirebaseFirestore? store}) => HomeRepositoryImpl(
    auth: auth,
    firestore: store ?? firestore,
    cache: cache,
  );

  Future<void> addTx(
    String id, {
    required DateTime at,
    String status = 'success',
    String payer = 'client1',
    String merchant = 'shop1',
    int amount = 1000,
  }) => firestore.collection('transactions').doc(id).set({
    'type': 'qr_payment',
    'status': status,
    'amount': amount,
    'payerUid': payer,
    'payerName': 'Kofi Mensah',
    'merchantUid': merchant,
    'merchantName': 'Chez Mama Afi',
    'participants': [payer, merchant],
    'createdAt': Timestamp.fromDate(at),
  });

  group('loadMerchant', () {
    test('sans demande : null, et le cache le retient', () async {
      final result = await build().loadMerchant();

      expect(result.getOrElse(() => throw StateError('')), isNull);
      verify(
        () => cache.putJson('client1', 'merchant', <String, dynamic>{}),
      ).called(1);
    });

    test('demande en attente', () async {
      await firestore.collection('merchants').doc('client1').set({
        'status': 'pending',
        'shopName': 'Boutique Ama',
        'location': 'Lomé',
      });

      final merchant = (await build().loadMerchant()).getOrElse(
        () => throw StateError(''),
      );

      expect(merchant?.status, MerchantStatus.pending);
      expect(merchant?.shopName, 'Boutique Ama');
    });

    test('hors ligne : relit le cache', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('merchants'),
      ).thenThrow(Exception('hors ligne'));
      when(() => cache.getMap('client1', 'merchant')).thenReturn(
        CachedValue({
          'status': 'validated',
          'shopName': 'Boutique Ama',
          'merchantCode': '2W-WW001',
        }, DateTime.utc(2026)),
      );

      final merchant = (await build(
        store: failing,
      ).loadMerchant()).getOrElse(() => throw StateError(''));

      expect(merchant?.merchantCode, '2W-WW001');
    });

    test('hors ligne et sans cache : erreur réseau', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('merchants'),
      ).thenThrow(Exception('hors ligne'));

      final result = await build(store: failing).loadMerchant();

      expect(
        result.swap().getOrElse(() => throw StateError('')).id,
        NetworkError.networkUnavailableId,
      );
    });
  });

  group('loadRecentTransactions', () {
    test('les plus récentes d\'abord, limitées à 3', () async {
      await addTx('t1', at: DateTime.utc(2026, 12, 1));
      await addTx('t2', at: DateTime.utc(2026, 12, 3));
      await addTx('t3', at: DateTime.utc(2026, 12, 2));
      await addTx('t4', at: DateTime.utc(2026, 12, 4));

      final items = (await build().loadRecentTransactions()).getOrElse(
        () => throw StateError(''),
      );

      expect(items.map((i) => i.id), ['t4', 't2', 't3']);
    });

    test('ignore les paiements refusés et ceux des autres', () async {
      await addTx('ok', at: DateTime.utc(2026, 12, 1));
      await addTx('refuse', at: DateTime.utc(2026, 12, 2), status: 'refused');
      await addTx(
        'autre',
        at: DateTime.utc(2026, 12, 3),
        payer: 'inconnu',
        merchant: 'shop2',
      );

      final items = (await build().loadRecentTransactions()).getOrElse(
        () => throw StateError(''),
      );

      expect(items.map((i) => i.id), ['ok']);
    });

    test('le marchand voit le même paiement en crédit', () async {
      await addTx('t1', at: DateTime.utc(2026, 12, 1));
      auth = MockFirebaseAuth(mockUser: MockUser(uid: 'shop1'));
      await auth.signInWithCustomToken('x');

      final items = (await build().loadRecentTransactions()).getOrElse(
        () => throw StateError(''),
      );

      expect(items.single.direction, TransactionDirection.credit);
      expect(items.single.title, 'Kofi Mensah');
    });

    test('hors ligne : relit le cache', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('transactions'),
      ).thenThrow(Exception('hors ligne'));
      final cached = TransactionItem(
        id: 'c1',
        kind: TransactionKind.qrPayment,
        direction: TransactionDirection.debit,
        amount: 500,
        title: 'Chez Mama Afi',
        createdAt: DateTime.utc(2026, 12, 1),
      );
      when(
        () => cache.getMapList('client1', 'recent_transactions'),
      ).thenReturn(CachedValue([cached.toJson()], DateTime.utc(2026)));

      final items = (await build(
        store: failing,
      ).loadRecentTransactions()).getOrElse(() => throw StateError(''));

      expect(items, [cached]);
    });
  });

  group('loadUnreadCount', () {
    Future<void> addNotification(String id, String uid, {required bool read}) =>
        firestore.collection('notifications').doc(id).set({
          'uid': uid,
          'read': read,
          'title': 'x',
        });

    test('compte seulement mes notifications non lues', () async {
      await addNotification('n1', 'client1', read: false);
      await addNotification('n2', 'client1', read: false);
      await addNotification('n3', 'client1', read: true);
      await addNotification('n4', 'autre', read: false);

      final count = (await build().loadUnreadCount()).getOrElse(
        () => throw StateError(''),
      );

      expect(count, 2);
    });

    test('plafonné à 10', () async {
      for (var i = 0; i < 14; i++) {
        await addNotification('n$i', 'client1', read: false);
      }

      final count = (await build().loadUnreadCount()).getOrElse(
        () => throw StateError(''),
      );

      expect(count, HomeRepositoryImpl.unreadCap);
    });

    test('hors ligne : relit le cache', () async {
      final failing = _MockFirestore();
      when(
        () => failing.collection('notifications'),
      ).thenThrow(Exception('hors ligne'));
      when(
        () => cache.getMap('client1', 'unread_count'),
      ).thenReturn(CachedValue({'count': 3}, DateTime.utc(2026)));

      final count = (await build(
        store: failing,
      ).loadUnreadCount()).getOrElse(() => throw StateError(''));

      expect(count, 3);
    });
  });

  test('sans session : erreur « non connecté »', () async {
    await auth.signOut();

    final result = await build().loadMerchant();

    expect(
      result.swap().getOrElse(() => throw StateError('')).id,
      'unauthenticated',
    );
  });
}

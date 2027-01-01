import 'package:dartz/dartz.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/pay/models/merchant_preview.dart';
import 'package:two_w/features/pay/repositories/pay_repository_impl.dart';

import '../../support/fake_pay_repository.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

/// Un cache en mémoire, assez fidèle pour tester les récents.
class _MemoryCache extends Mock implements LocalCache {
  final Map<String, Object> store = {};

  @override
  Future<void> putJson(String uid, String key, Object json) async =>
      store['$uid/$key'] = json;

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

void main() {
  late _MockFunctions functions;
  late _MemoryCache cache;
  late MockFirebaseAuth auth;

  setUp(() async {
    functions = _MockFunctions();
    cache = _MemoryCache();
    auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
    await auth.signInWithCustomToken('x');
  });

  PayRepositoryImpl build() =>
      PayRepositoryImpl(functions: functions, auth: auth, cache: cache);

  test('lookupMerchant appelle la fonction avec l\'ID normalisé', () async {
    when(
      () => functions.call('lookupMerchant', any()),
    ).thenAnswer((_) async => Right(boutiqueAma.toJson()));

    final result = await build().lookupMerchant('2W-WW001');

    expect(result, const Right<NetworkError, MerchantPreview>(boutiqueAma));
    verify(
      () => functions.call('lookupMerchant', {'merchantCode': '2W-WW001'}),
    ).called(1);
  });

  test('pay envoie montant, PIN et clé d\'idempotence', () async {
    when(() => functions.call('pay', any())).thenAnswer(
      (_) async => const Right(<String, dynamic>{
        'transactionId': 'u1_k',
        'reference': 'TX1',
        'amount': 5000,
        'payerName': 'Kofi',
        'merchantName': 'Ama',
        'merchantCode': '2W-WW001',
        'newBalance': 15000,
        'createdAt': 1766313720000,
      }),
    );

    final result = await build().pay(
      merchantCode: '2W-WW001',
      amount: 5000,
      pin: '1234',
      idempotencyKey: 'KEY-1234567890123456',
    );

    expect(result.getOrElse(() => throw StateError('')).newBalance, 15000);
    verify(
      () => functions.call('pay', {
        'merchantCode': '2W-WW001',
        'amount': 5000,
        'pin': '1234',
        'idempotencyKey': 'KEY-1234567890123456',
      }),
    ).called(1);
  });

  test('l\'erreur de l\'API est rendue telle quelle', () async {
    const error = NetworkError(
      id: 'insufficient_funds',
      message: 'Solde insuffisant.',
    );
    when(
      () => functions.call('pay', any()),
    ).thenAnswer((_) async => const Left(error));

    final result = await build().pay(
      merchantCode: '2W-WW001',
      amount: 5000,
      pin: '1234',
      idempotencyKey: 'KEY-1234567890123456',
    );

    expect(result, const Left<NetworkError, dynamic>(error));
  });

  group('marchands récents', () {
    MerchantPreview shop(int n) =>
        MerchantPreview(merchantCode: '2W-WW00$n', shopName: 'Boutique $n');

    test('vide au départ', () {
      expect(build().recentMerchants(), isEmpty);
    });

    test('le plus récent d\'abord', () async {
      final repo = build();
      await repo.rememberMerchant(shop(1));
      await repo.rememberMerchant(shop(2));

      expect(repo.recentMerchants().map((m) => m.merchantCode), [
        '2W-WW002',
        '2W-WW001',
      ]);
    });

    test('un marchand déjà présent remonte en tête sans doublon', () async {
      final repo = build();
      await repo.rememberMerchant(shop(1));
      await repo.rememberMerchant(shop(2));
      await repo.rememberMerchant(shop(1));

      expect(repo.recentMerchants().map((m) => m.merchantCode), [
        '2W-WW001',
        '2W-WW002',
      ]);
    });

    test('5 marchands au plus', () async {
      final repo = build();
      for (var i = 1; i <= 7; i++) {
        await repo.rememberMerchant(shop(i));
      }

      final codes = repo.recentMerchants().map((m) => m.merchantCode).toList();
      expect(codes.length, PayRepositoryImpl.maxRecents);
      expect(codes.first, '2W-WW007');
    });

    test('sans session : rien n\'est lu ni gardé', () async {
      await auth.signOut();
      final repo = build();

      await repo.rememberMerchant(shop(1));

      expect(repo.recentMerchants(), isEmpty);
      expect(cache.store, isEmpty);
    });
  });
}

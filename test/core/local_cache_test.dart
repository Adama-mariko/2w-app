import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/storage/cache_key_store.dart';

class _MemoryKeyStore implements CacheKeyStore {
  _MemoryKeyStore(int seed)
    : _key = List<int>.generate(32, (i) => (i * seed) % 256);

  final List<int> _key;

  @override
  Future<List<int>> loadOrCreateKey() async => _key;
}

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('two_w_cache_test');
    Hive.init(directory.path);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  Future<LocalCache> openCache({int seed = 7, String name = 'cache'}) async {
    final cache = LocalCache(_MemoryKeyStore(seed), boxName: name);
    await cache.init();
    return cache;
  }

  test('relit ce qui a été enregistré, avec sa date', () async {
    final cache = await openCache();
    final before = DateTime.now().toUtc().subtract(const Duration(seconds: 1));

    await cache.putJson('u1', 'profile', {
      'name': 'Kofi Mensah',
      'balance': 15000,
    });
    final value = cache.getMap('u1', 'profile');

    expect(value!.data, {'name': 'Kofi Mensah', 'balance': 15000});
    expect(value.savedAt.isAfter(before), isTrue);
  });

  test('range une liste de transactions', () async {
    final cache = await openCache();
    await cache.putJson('u1', 'transactions', [
      {'reference': 'TX-8F3A21', 'amount': 5000},
      {'reference': 'TX-1B2C3D', 'amount': 2500},
    ]);

    final value = cache.getMapList('u1', 'transactions');

    expect(value!.data.map((t) => t['reference']), ['TX-8F3A21', 'TX-1B2C3D']);
  });

  test('renvoie null pour une donnée absente ou d\'un autre type', () async {
    final cache = await openCache();
    await cache.putJson('u1', 'profile', {'name': 'Kofi'});

    expect(cache.getMap('u1', 'inconnu'), isNull);
    expect(cache.getMapList('u1', 'profile'), isNull);
    expect(cache.getMap('u1', 'profile'), isNotNull);
  });

  test('sépare les données de deux utilisateurs', () async {
    final cache = await openCache();
    await cache.putJson('u1', 'profile', {'name': 'Kofi'});
    await cache.putJson('u2', 'profile', {'name': 'Ama'});

    expect(cache.getMap('u1', 'profile')!.data['name'], 'Kofi');
    expect(cache.getMap('u2', 'profile')!.data['name'], 'Ama');
  });

  test('remplace une valeur et en supprime une', () async {
    final cache = await openCache();
    await cache.putJson('u1', 'profile', {'balance': 1});
    await cache.putJson('u1', 'profile', {'balance': 2});
    expect(cache.getMap('u1', 'profile')!.data['balance'], 2);

    await cache.remove('u1', 'profile');
    expect(cache.getMap('u1', 'profile'), isNull);
  });

  test('se vide à la déconnexion, pour tous les comptes', () async {
    final cache = await openCache();
    await cache.putJson('u1', 'profile', {'name': 'Kofi'});
    await cache.putJson('u2', 'profile', {'name': 'Ama'});

    await cache.clear();

    expect(cache.getMap('u1', 'profile'), isNull);
    expect(cache.getMap('u2', 'profile'), isNull);
  });

  test('garde les données après fermeture et réouverture', () async {
    var cache = await openCache(name: 'persist');
    await cache.putJson('u1', 'profile', {'name': 'Kofi'});
    await cache.close();

    cache = await openCache(name: 'persist');

    expect(cache.getMap('u1', 'profile')!.data['name'], 'Kofi');
  });

  test(
    'chiffre le fichier : le nom n\'apparaît pas en clair sur le disque',
    () async {
      final cache = await openCache(name: 'secret');
      await cache.putJson('u1', 'profile', {
        'name': 'Kofi Mensah',
        'phone': '+22890123456',
      });
      await cache.close();

      final bytes = File('${directory.path}/secret.hive').readAsBytesSync();
      final text = String.fromCharCodes(bytes);

      expect(text.contains('Kofi'), isFalse);
      expect(text.contains('22890123456'), isFalse);
    },
  );

  test('repart d\'un cache vide quand la clé a changé, sans planter', () async {
    var cache = await openCache(seed: 7, name: 'lost_key');
    await cache.putJson('u1', 'profile', {'name': 'Kofi'});
    await cache.close();

    cache = await openCache(seed: 11, name: 'lost_key');

    expect(cache.getMap('u1', 'profile'), isNull);
    await cache.putJson('u1', 'profile', {'name': 'Ama'});
    expect(cache.getMap('u1', 'profile')!.data['name'], 'Ama');
  });

  test('ignore une entrée abîmée', () async {
    final cache = await openCache(name: 'broken');
    await Hive.box<String>('broken').put('u1:profile', 'pas du json');

    expect(cache.getMap('u1', 'profile'), isNull);
  });

  test('refuse d\'être utilisé avant init()', () {
    final cache = LocalCache(_MemoryKeyStore(7), boxName: 'never_opened');

    expect(() => cache.getMap('u1', 'profile'), throwsStateError);
  });
}

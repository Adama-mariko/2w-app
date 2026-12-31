import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/repositories/auth_repository_impl.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

class _MockCache extends Mock implements LocalCache {}

class _MockFirestore extends Mock implements FirebaseFirestore {}

void main() {
  late _MockFunctions functions;
  late _MockCache cache;
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore firestore;
  late SharedPreferences preferences;

  setUpAll(() => registerFallbackValue(<String, dynamic>{}));

  setUp(() async {
    functions = _MockFunctions();
    cache = _MockCache();
    auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
    firestore = FakeFirebaseFirestore();
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();

    when(() => cache.putJson(any(), any(), any())).thenAnswer((_) async {});
    when(() => cache.clear()).thenAnswer((_) async {});
    when(() => cache.getMap(any(), any())).thenReturn(null);

    await firestore.collection('users').doc('u1').set({
      'name': 'Kofi Mensah',
      'phone': '+22890123456',
      'userCode': '2W-US001',
      'balance': 1500,
      'blocked': false,
      'mustChangePin': false,
    });
  });

  AuthRepositoryImpl build({FirebaseFirestore? store}) => AuthRepositoryImpl(
    functions: functions,
    auth: auth,
    firestore: store ?? firestore,
    cache: cache,
    preferences: preferences,
  );

  Right<NetworkError, Map<String, dynamic>> ok(Map<String, dynamic> data) =>
      Right(data);

  group('login', () {
    test('ouvre la session, lit le profil et le met en cache', () async {
      when(() => functions.call('login', any())).thenAnswer(
        (_) async => ok({'uid': 'u1', 'token': 'jeton', 'mustChangePin': true}),
      );
      final repository = build();
      expect(repository.hasAccountOnDevice, isFalse);

      final result = await repository.login(phone: '+22890123456', pin: '1234');

      final login = result.getOrElse(
        () => throw StateError('attendu : succès'),
      );
      expect(login.profile.name, 'Kofi Mensah');
      expect(login.profile.balance, 1500);
      expect(login.mustChangePin, isTrue);
      expect(repository.isSignedIn, isTrue);
      expect(repository.hasAccountOnDevice, isTrue);
      verify(() => cache.putJson('u1', 'profile', any())).called(1);
    });

    test('transmet le numéro et le PIN à l\'API', () async {
      when(
        () => functions.call('login', any()),
      ).thenAnswer((_) async => ok({'token': 'jeton'}));

      await build().login(phone: '+22890123456', pin: '1234');

      verify(
        () => functions.call('login', {'phone': '+22890123456', 'pin': '1234'}),
      ).called(1);
    });

    test('une erreur de l\'API n\'ouvre aucune session', () async {
      when(() => functions.call('login', any())).thenAnswer(
        (_) async => const Left(
          NetworkError(
            id: 'pin_incorrect',
            message: 'Faux',
            extras: {'attemptsLeft': 2},
          ),
        ),
      );
      final repository = build();

      final result = await repository.login(phone: '+22890123456', pin: '0000');

      expect(
        result.swap().getOrElse(() => throw StateError('')).id,
        'pin_incorrect',
      );
      expect(repository.isSignedIn, isFalse);
      expect(repository.hasAccountOnDevice, isFalse);
    });

    test('un jeton absent donne une erreur', () async {
      when(
        () => functions.call('login', any()),
      ).thenAnswer((_) async => ok({'uid': 'u1'}));

      final result = await build().login(phone: '+22890123456', pin: '1234');

      expect(result.isLeft(), isTrue);
    });
  });

  group('phoneHasAccount', () {
    test('interroge checkPhone et lit exists', () async {
      when(
        () => functions.call('checkPhone', any()),
      ).thenAnswer((_) async => ok({'exists': true}));

      final result = await build().phoneHasAccount('+22890123456');

      expect(result, const Right<NetworkError, bool>(true));
      verify(
        () => functions.call('checkPhone', {'phone': '+22890123456'}),
      ).called(1);
    });

    test('numéro sans compte : faux', () async {
      when(
        () => functions.call('checkPhone', any()),
      ).thenAnswer((_) async => ok({'exists': false}));

      final result = await build().phoneHasAccount('+22891111111');

      expect(result, const Right<NetworkError, bool>(false));
    });

    test('réponse inattendue : faux, jamais « vrai » par erreur', () async {
      when(
        () => functions.call('checkPhone', any()),
      ).thenAnswer((_) async => ok({}));

      final result = await build().phoneHasAccount('+22891111111');

      expect(result, const Right<NetworkError, bool>(false));
    });

    test('erreur réseau transmise', () async {
      when(
        () => functions.call('checkPhone', any()),
      ).thenAnswer((_) async => Left(NetworkError.unavailable()));

      final result = await build().phoneHasAccount('+22890123456');

      expect(result.isLeft(), isTrue);
    });
  });

  group('register', () {
    test('crée le compte et renvoie le profil', () async {
      when(() => functions.call('register', any())).thenAnswer(
        (_) async =>
            ok({'uid': 'u1', 'userCode': '2W-US001', 'token': 'jeton'}),
      );

      final result = await build().register(
        name: 'Kofi Mensah',
        phone: '+22890123456',
        pin: '1234',
      );

      expect(result.getOrElse(() => throw StateError('')).userCode, '2W-US001');
      verify(
        () => functions.call('register', {
          'name': 'Kofi Mensah',
          'phone': '+22890123456',
          'pin': '1234',
        }),
      ).called(1);
    });

    test('profil illisible juste après : garde le compte créé', () async {
      when(() => functions.call('register', any())).thenAnswer(
        (_) async =>
            ok({'uid': 'u1', 'userCode': '2W-US009', 'token': 'jeton'}),
      );
      final failing = _MockFirestore();
      when(
        () => failing.collection('users'),
      ).thenThrow(Exception('hors ligne'));

      final result = await build(
        store: failing,
      ).register(name: 'Kofi Mensah', phone: '+22890123456', pin: '1234');

      final profile = result.getOrElse(() => throw StateError(''));
      expect(profile.userCode, '2W-US009');
      expect(profile.balance, 0);
    });

    test('numéro déjà inscrit : erreur transmise', () async {
      when(() => functions.call('register', any())).thenAnswer(
        (_) async => const Left(
          NetworkError(id: 'phone_already_registered', message: 'Déjà'),
        ),
      );

      final result = await build().register(
        name: 'Kofi',
        phone: '+22890123456',
        pin: '1234',
      );

      expect(
        result.swap().getOrElse(() => throw StateError('')).id,
        'phone_already_registered',
      );
    });
  });

  group('loadProfile', () {
    test('sans session : erreur', () async {
      final result = await build().loadProfile();
      expect(result.isLeft(), isTrue);
    });

    test('hors ligne : relit le cache', () async {
      await auth.signInWithCustomToken('x');
      final failing = _MockFirestore();
      when(
        () => failing.collection('users'),
      ).thenThrow(Exception('hors ligne'));
      when(() => cache.getMap('u1', 'profile')).thenReturn(
        CachedValue({
          'uid': 'u1',
          'name': 'Kofi en cache',
          'phone': '+22890123456',
          'userCode': '2W-US001',
          'balance': 700,
        }, DateTime.utc(2026)),
      );

      final result = await build(store: failing).loadProfile();

      final profile = result.getOrElse(() => throw StateError(''));
      expect(profile.name, 'Kofi en cache');
      expect(profile.balance, 700);
    });

    test('hors ligne et sans cache : réseau indisponible', () async {
      await auth.signInWithCustomToken('x');
      final failing = _MockFirestore();
      when(
        () => failing.collection('users'),
      ).thenThrow(Exception('hors ligne'));

      final result = await build(store: failing).loadProfile();

      expect(
        result.swap().getOrElse(() => throw StateError('')).id,
        NetworkError.networkUnavailableId,
      );
    });
  });

  group('changePin', () {
    test('envoie l\'ancien et le nouveau PIN', () async {
      when(
        () => functions.call('changePin', any()),
      ).thenAnswer((_) async => ok({'ok': true}));

      final result = await build().changePin(
        currentPin: '1111',
        newPin: '2222',
      );

      expect(result, const Right<NetworkError, Unit>(unit));
      verify(
        () => functions.call('changePin', {
          'currentPin': '1111',
          'newPin': '2222',
        }),
      ).called(1);
    });
  });

  test('signOut efface le cache et ferme la session', () async {
    await auth.signInWithCustomToken('x');
    final repository = build();
    expect(repository.isSignedIn, isTrue);

    await repository.signOut();

    expect(repository.isSignedIn, isFalse);
    verify(() => cache.clear()).called(1);
  });
}

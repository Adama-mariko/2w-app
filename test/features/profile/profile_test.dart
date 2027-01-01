import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage_mocks/firebase_storage_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/camera/capture_guide.dart';
import 'package:two_w/core/hive/local_cache.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/utils/date_format.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/profile/repositories/profile_repository_impl.dart';
import 'package:two_w/features/profile/view/profile_view.dart';
import 'package:two_w/features/profile/view_model/profile_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_home_repository.dart';
import '../../support/fake_merchant.dart';
import '../../support/fake_profile_push.dart';
import '../../support/pay_test_app.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

/// Cache en mémoire.
class _MemoryCache extends Mock implements LocalCache {
  final Map<String, Object> store = {};

  @override
  Future<void> putJson(String uid, String key, Object json) async =>
      store['$uid/$key'] = json;

  @override
  Future<void> remove(String uid, String key) async =>
      store.remove('$uid/$key');

  @override
  CachedValue<Map<String, dynamic>>? getMap(String uid, String key) {
    final value = store['$uid/$key'];
    if (value is! Map) return null;
    return CachedValue(Map<String, dynamic>.from(value), DateTime.utc(2026));
  }
}

Uint8List jpeg({int width = 1000, int height = 600}) =>
    Uint8List.fromList(img.encodeJpg(img.Image(width: width, height: height)));

UserProfile profileWith({String? photoPath, DateTime? createdAt}) =>
    UserProfile(
      uid: 'u1',
      name: 'Kofi Mensah',
      phone: '+22890123456',
      userCode: '2W-US001',
      balance: 0,
      photoPath: photoPath,
      createdAt: createdAt ?? DateTime.utc(2026, 12, 3),
    );

void main() {
  group('Dates et photo', () {
    test('« Décembre 2026 »', () {
      expect(formatMonthYear(DateTime.utc(2026, 12, 3)), 'Décembre 2026');
      expect(formatMonthYear(DateTime.utc(2027, 2, 1)), 'Février 2027');
    });

    test('shrinkAvatar réduit à 512 px et garde le format JPEG', () {
      final small = img.decodeJpg(shrinkAvatar(jpeg()))!;
      expect((small.width, small.height), (512, 307));

      final tall = img.decodeJpg(shrinkAvatar(jpeg(width: 400, height: 1200)))!;
      expect(tall.height, 512);

      final already = img.decodeJpg(
        shrinkAvatar(jpeg(width: 200, height: 100)),
      )!;
      expect((already.width, already.height), (200, 100));
    });

    test('shrinkAvatar refuse ce qui n\'est pas une image', () {
      expect(
        () => shrinkAvatar(Uint8List.fromList([1, 2, 3])),
        throwsFormatException,
      );
    });
  });

  group('ProfileRepositoryImpl', () {
    late _MockFunctions functions;
    late _MemoryCache cache;
    late MockFirebaseAuth auth;
    late MockFirebaseStorage storage;

    setUp(() async {
      functions = _MockFunctions();
      cache = _MemoryCache();
      storage = MockFirebaseStorage();
      auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
      await auth.signInWithCustomToken('x');
      when(
        () => functions.call('updateProfile', any()),
      ).thenAnswer((_) async => const Right({'name': 'x'}));
    });

    ProfileRepositoryImpl build() => ProfileRepositoryImpl(
      functions: functions,
      auth: auth,
      storage: storage,
      cache: cache,
    );

    test('sans photo : pas d\'avatar, et le cache est vidé', () async {
      cache.store['u1/avatar'] = {'data': 'xx'};

      expect(await build().loadAvatar(profileWith()), isNull);
      expect(cache.store['u1/avatar'], isNull);
    });

    test('envoie la photo dans Storage puis appelle updateProfile', () async {
      final photo = jpeg(width: 50, height: 50);

      final result = await build().save(name: 'Ama', photo: photo);

      expect(result.isRight(), isTrue);
      verify(
        () => functions.call('updateProfile', {'name': 'Ama', 'photo': 'set'}),
      ).called(1);
      final stored = await storage.ref('users/u1/avatar.jpg').getData();
      expect(stored, photo);
      expect(cache.store['u1/avatar'], isNotNull);
    });

    test('relit la photo depuis Storage', () async {
      final photo = jpeg(width: 50, height: 50);
      await build().save(photo: photo);

      final loaded = await build().loadAvatar(
        profileWith(photoPath: 'users/u1/avatar.jpg'),
      );

      expect(loaded, photo);
    });

    test('photo introuvable : dernière copie du cache', () async {
      final photo = jpeg(width: 50, height: 50);
      await build().save(photo: photo);
      final other = MockFirebaseStorage();
      final offline = ProfileRepositoryImpl(
        functions: functions,
        auth: auth,
        storage: other,
        cache: cache,
      );

      final loaded = await offline.loadAvatar(
        profileWith(photoPath: 'users/u1/avatar.jpg'),
      );

      expect(loaded, photo);
    });

    test('nom seul : pas d\'envoi de photo', () async {
      await build().save(name: 'Ama');

      verify(() => functions.call('updateProfile', {'name': 'Ama'})).called(1);
    });

    test('suppression de la photo', () async {
      cache.store['u1/avatar'] = {'data': 'xx'};

      await build().save(removePhoto: true);

      verify(
        () => functions.call('updateProfile', {'photo': 'remove'}),
      ).called(1);
      expect(cache.store['u1/avatar'], isNull);
    });

    test('refus de l\'API : erreur gardée, cache intact', () async {
      when(() => functions.call('updateProfile', any())).thenAnswer(
        (_) async => const Left(
          NetworkError(id: 'name_too_short', message: 'Nom trop court.'),
        ),
      );

      final result = await build().save(
        name: 'A',
        photo: jpeg(width: 20, height: 20),
      );

      expect(
        result.swap().getOrElse(() => NetworkError.unknown()).message,
        'Nom trop court.',
      );
      expect(cache.store['u1/avatar'], isNull);
    });

    test('sans session : erreur', () async {
      await auth.signOut();

      expect((await build().save(name: 'Ama')).isLeft(), isTrue);
      expect(await build().loadAvatar(profileWith(photoPath: 'x')), isNull);
    });
  });

  group('ProfileViewModel', () {
    late FakeAuthRepository auth;
    late FakeHomeRepository home;
    late FakeProfileRepository repo;
    late FakePhotoService photos;

    setUp(() {
      auth = FakeAuthRepository()
        ..profileResponse = Right(
          profileWith(photoPath: 'users/u1/avatar.jpg'),
        );
      home = FakeHomeRepository();
      repo = FakeProfileRepository()..avatar = jpeg(width: 40, height: 40);
      photos = FakePhotoService();
    });

    ProfileViewModel build() => ProfileViewModel(
      auth: auth,
      home: home,
      repository: repo,
      photos: photos,
    );

    test('charge le profil, la photo et le rôle', () async {
      home.merchantResponse = const Right(
        MerchantInfo(
          status: MerchantStatus.validated,
          shopName: 'Boutique Ama',
          merchantCode: '2W-WW001',
        ),
      );
      final vm = build();
      await vm.load();

      expect(vm.name, 'Kofi Mensah');
      expect(vm.hasPhoto, isTrue);
      expect(vm.roleLabel, 'Client · Marchand');
      expect(vm.shopLine, 'Boutique Ama · 2W-WW001');
    });

    test('client simple : pas de boutique', () async {
      final vm = build();
      await vm.load();

      expect(vm.roleLabel, 'Client');
      expect(vm.shopLine, isNull);
    });

    test(
      'Enregistrer n\'est possible que s\'il y a un changement valide',
      () async {
        final vm = build();
        await vm.load();
        expect(vm.canSave, isFalse);

        vm.setName('  Ama   Koffi ');
        expect(vm.cleanName, 'Ama Koffi');
        expect(vm.canSave, isTrue);

        vm.setName('A');
        expect(vm.canSave, isFalse);

        vm.setName('Kofi Mensah');
        expect(vm.canSave, isFalse);
      },
    );

    test(
      'la photo prise est réduite et n\'est envoyée qu\'à l\'enregistrement',
      () async {
        photos.next = jpeg();
        final vm = build();
        await vm.load();

        await vm.takePhoto();
        expect(photos.calls, [CaptureGuide.selfie]);
        expect(vm.canSave, isTrue);
        expect(repo.saved, isEmpty);

        expect(await vm.save(), isTrue);
        final saved = repo.saved.single;
        expect(saved.name, isNull);
        expect(img.decodeJpg(saved.photo!)!.width, 512);
      },
    );

    test('caméra fermée sans photo : rien ne change', () async {
      photos.next = null;
      final vm = build();
      await vm.load();

      await vm.takePhoto();

      expect(vm.canSave, isFalse);
      expect(vm.error, isNull);
    });

    test('photo illisible : message', () async {
      photos.next = Uint8List.fromList([1, 2, 3]);
      final vm = build();
      await vm.load();

      await vm.takePhoto();

      expect(vm.error, isNotNull);
      expect(vm.canSave, isFalse);
    });

    test('supprimer la photo', () async {
      final vm = build();
      await vm.load();

      vm.removePhoto();
      expect(vm.hasPhoto, isFalse);
      expect(vm.canSave, isTrue);

      await vm.save();
      expect(repo.saved.single.remove, isTrue);
    });

    test('supprimer quand il n\'y a pas de photo ne change rien', () async {
      repo.avatar = null;
      final vm = build();
      await vm.load();

      vm.removePhoto();

      expect(vm.canSave, isFalse);
    });

    test('refus de l\'API : le message reste, rien n\'est perdu', () async {
      repo.saveResponse = const Left(
        NetworkError(id: 'x', message: 'Nom refusé.'),
      );
      final vm = build();
      await vm.load();
      vm.setName('Ama');

      expect(await vm.save(), isFalse);

      expect(vm.error, 'Nom refusé.');
      expect(vm.canSave, isTrue);
    });

    test('un seul enregistrement à la fois', () async {
      final vm = build();
      await vm.load();
      vm.setName('Ama');

      final results = await Future.wait([vm.save(), vm.save()]);

      expect(results, [true, false]);
      expect(repo.saved, hasLength(1));
    });
  });

  group('Écran 28 · Profil', () {
    late FakeAuthRepository auth;
    late FakeHomeRepository home;
    late FakeProfileRepository repo;
    late FakePhotoService photos;

    setUp(() {
      auth = FakeAuthRepository()..profileResponse = Right(profileWith());
      home = FakeHomeRepository();
      repo = FakeProfileRepository();
      photos = FakePhotoService();
    });

    Future<void> show(WidgetTester tester, {Size? size}) => pumpPayApp(
      tester,
      ProfileView(
        viewModel: ProfileViewModel(
          auth: auth,
          home: home,
          repository: repo,
          photos: photos,
        ),
      ),
      size: size ?? const Size(480, 1400),
    );

    testWidgets(
      'champs de la maquette : nom, numéro verrouillé, membre depuis',
      (tester) async {
        await show(tester);

        expect(find.text('Mon profil'), findsOneWidget);
        expect(find.text('Client'), findsOneWidget);
        expect(find.text('+228 90 12 34 56'), findsOneWidget);
        expect(find.text('Décembre 2026'), findsOneWidget);
        expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
        expect(find.byKey(const ValueKey('profile_shop')), findsNothing);
        expect(find.text('KM'), findsOneWidget);
      },
    );

    testWidgets('marchand validé : ligne Boutique et rôle', (tester) async {
      home.merchantResponse = const Right(
        MerchantInfo(
          status: MerchantStatus.validated,
          shopName: 'Boutique Ama',
          merchantCode: '2W-WW001',
        ),
      );
      await show(tester);

      expect(find.text('Boutique Ama · 2W-WW001'), findsOneWidget);
      expect(find.text('Client · Marchand'), findsOneWidget);
    });

    testWidgets(
      'Enregistrer est grisé jusqu\'à un changement, puis enregistre',
      (tester) async {
        await show(tester);
        expect(
          tester
              .widget<FilledButton>(find.byKey(const ValueKey('profile_save')))
              .onPressed,
          isNull,
        );

        await tester.enterText(
          find.byKey(const ValueKey('profile_name')),
          'Ama Koffi',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('profile_save')));
        await tester.pumpAndSettle();

        expect(repo.saved.single.name, 'Ama Koffi');
      },
    );

    testWidgets('nom trop court : message', (tester) async {
      await show(tester);

      await tester.enterText(find.byKey(const ValueKey('profile_name')), 'A');
      await tester.pumpAndSettle();

      expect(
        find.text('Entrez votre nom (2 lettres minimum).'),
        findsOneWidget,
      );
    });

    testWidgets('l\'appareil photo ouvre la caméra selfie', (tester) async {
      photos.next = jpeg(width: 100, height: 100);
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('photo_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('photo_remove')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('photo_take')));
      await tester.pumpAndSettle();

      expect(photos.calls, [CaptureGuide.selfie]);
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('profile_save')))
            .onPressed,
        isNotNull,
      );
    });

    testWidgets('avec une photo : option « Supprimer la photo »', (
      tester,
    ) async {
      auth.profileResponse = Right(
        profileWith(photoPath: 'users/u1/avatar.jpg'),
      );
      repo.avatar = jpeg(width: 40, height: 40);
      await show(tester);

      await tester.tap(find.byKey(const ValueKey('photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('photo_remove')));
      await tester.pumpAndSettle();

      expect(find.text('KM'), findsOneWidget);
    });

    testWidgets('profil illisible sans réseau : message', (tester) async {
      auth.profileResponse = Left(NetworkError.unavailable());
      await show(tester);

      expect(find.byKey(const ValueKey('profile_error')), findsOneWidget);
    });

    testWidgets('320 px avec un long nom : aucun débordement', (tester) async {
      auth.profileResponse = Right(
        UserProfile(
          uid: 'u1',
          name: 'Un nom vraiment très très très très long pour le test',
          phone: '+22890123456',
          userCode: '2W-US001',
          balance: 0,
          createdAt: DateTime.utc(2026, 12),
        ),
      );
      await show(tester, size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });
}

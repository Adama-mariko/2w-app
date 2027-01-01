import 'dart:async';
import 'dart:typed_data';

import 'package:dartz/dartz.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_storage_mocks/firebase_storage_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:two_w/core/network/functions_client.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/merchant/repositories/merchant_repository.dart';
import 'package:two_w/features/merchant/repositories/merchant_repository_impl.dart';

import '../../support/fake_merchant.dart';

class _MockFunctions extends Mock implements FunctionsClient {}

void main() {
  late _MockFunctions functions;
  late MockFirebaseStorage storage;
  late MockFirebaseAuth auth;

  final documents = MerchantDocuments(
    idFront: tinyJpeg,
    idBack: tinyJpeg,
    photo: tinyJpeg,
  );

  setUp(() async {
    functions = _MockFunctions();
    storage = MockFirebaseStorage();
    auth = MockFirebaseAuth(mockUser: MockUser(uid: 'u1'));
    await auth.signInWithCustomToken('x');
    when(() => functions.call(any(), any())).thenAnswer(
      (_) async => const Right(<String, dynamic>{'status': 'pending'}),
    );
  });

  MerchantRepositoryImpl build() => MerchantRepositoryImpl(
    functions: functions,
    auth: auth,
    storage: storage,
  );

  test(
    'envoie les 3 pièces aux chemins attendus par l\'API puis la demande',
    () async {
      final result = await build().submit(
        shopName: 'Boutique Ama',
        location: 'Lomé',
        documents: documents,
      );

      expect(result.isRight(), isTrue);
      for (final file in ['id_front.jpg', 'id_back.jpg', 'photo.jpg']) {
        final bytes = await storage.ref('merchants/u1/$file').getData();
        expect(bytes, tinyJpeg, reason: file);
      }
      verify(
        () => functions.call('becomeMerchant', {
          'shopName': 'Boutique Ama',
          'location': 'Lomé',
        }),
      ).called(1);
    },
  );

  test('l\'erreur de l\'API est rendue telle quelle', () async {
    const error = NetworkError(
      id: 'merchant_already_exists',
      message: 'Une demande existe déjà.',
    );
    when(
      () => functions.call(any(), any()),
    ).thenAnswer((_) async => const Left(error));

    final result = await build().submit(
      shopName: 'Boutique Ama',
      location: 'Lomé',
      documents: documents,
    );

    expect(result, const Left<NetworkError, Unit>(error));
  });

  test('sans session : erreur « non connecté » et aucun envoi', () async {
    await auth.signOut();

    final result = await build().submit(
      shopName: 'Boutique Ama',
      location: 'Lomé',
      documents: documents,
    );

    expect(
      result.swap().getOrElse(() => throw StateError('')).id,
      'unauthenticated',
    );
    verifyNever(() => functions.call(any(), any()));
  });

  test(
    'des photos qui ne partent pas : erreur de délai, jamais de chargement sans fin',
    () async {
      final slow = MerchantRepositoryImpl(
        functions: functions,
        auth: auth,
        storage: _NeverStorage(),
        uploadTimeout: const Duration(milliseconds: 50),
      );

      final result = await slow.submit(
        shopName: 'Boutique Ama',
        location: 'Lomé',
        documents: documents,
      );

      expect(
        result.swap().getOrElse(() => throw StateError('')).id,
        NetworkError.timeoutId,
      );
      verifyNever(() => functions.call(any(), any()));
    },
  );
}

class _NeverStorage extends Mock implements FirebaseStorage {
  @override
  Reference ref([String? path]) => _NeverRef();
}

class _NeverRef extends Mock implements Reference {
  @override
  UploadTask putData(Uint8List data, [SettableMetadata? metadata]) =>
      _NeverTask();
}

/// Un envoi qui ne se termine jamais.
class _NeverTask extends Mock implements UploadTask {
  @override
  Future<S> then<S>(
    FutureOr<S> Function(TaskSnapshot value) onValue, {
    Function? onError,
  }) => Completer<S>().future;
}

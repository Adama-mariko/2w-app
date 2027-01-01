import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/camera/capture_guide.dart';
import 'package:two_w/core/common/view_models/base_view_model.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/merchant/view_model/become_merchant_view_model.dart';

import '../../support/fake_merchant.dart';

void main() {
  late FakeMerchantRepository repository;
  late FakePhotoService photos;
  late BecomeMerchantViewModel vm;

  setUp(() {
    repository = FakeMerchantRepository();
    photos = FakePhotoService()..next = tinyJpeg;
    vm = BecomeMerchantViewModel(repository: repository, photos: photos);
  });

  Future<void> fillAll() async {
    vm
      ..setShopName('Boutique Ama')
      ..setLocation('Grand Marché, Lomé');
    for (final piece in MerchantPiece.values) {
      await vm.pick(piece);
    }
  }

  test('au départ, « Envoyer » est inactif', () {
    expect(vm.canSubmit, isFalse);
  });

  test(
    'le bouton ne s\'active qu\'avec le nom, le lieu et les 3 pièces',
    () async {
      vm
        ..setShopName('Boutique Ama')
        ..setLocation('Lomé');
      expect(vm.canSubmit, isFalse);

      await vm.pick(MerchantPiece.idFront);
      await vm.pick(MerchantPiece.idBack);
      expect(vm.canSubmit, isFalse, reason: 'il manque la photo');

      await vm.pick(MerchantPiece.photo);
      expect(vm.canSubmit, isTrue);

      vm.setShopName(' A ');
      expect(vm.canSubmit, isFalse, reason: 'nom trop court');
    },
  );

  test('chaque pièce ouvre son cadre : CNI recto, CNI verso, selfie', () async {
    await vm.pick(MerchantPiece.idFront);
    await vm.pick(MerchantPiece.idBack);
    await vm.pick(MerchantPiece.photo);

    expect(photos.calls, [
      CaptureGuide.idFront,
      CaptureGuide.idBack,
      CaptureGuide.selfie,
    ]);
  });

  test('fermer la caméra sans photo ne change rien', () async {
    photos.next = null;
    await vm.pick(MerchantPiece.idFront);

    expect(vm.has(MerchantPiece.idFront), isFalse);
    expect(vm.error, isNull);
  });

  test('une photo illisible affiche un message', () async {
    photos.failure = const FormatException('x');
    await vm.pick(MerchantPiece.idFront);

    expect(vm.has(MerchantPiece.idFront), isFalse);
    expect(vm.error, contains('ne peut pas être lue'));
  });

  test('l\'envoi transmet les textes nettoyés et les 3 pièces', () async {
    await fillAll();
    vm
      ..setShopName('  Boutique Ama  ')
      ..setLocation(' Grand Marché ');
    final events = <RessourceViewModelEventType>[];
    vm.onEvent = (type, _) => events.add(type);

    await vm.submit();

    expect(repository.submits, 1);
    expect(repository.lastShopName, 'Boutique Ama');
    expect(repository.lastLocation, 'Grand Marché');
    expect(repository.lastDocuments?.idFront, tinyJpeg);
    expect(events, [RessourceViewModelEventType.success]);
    expect(vm.isSubmitting, isFalse);
  });

  test('un second appui pendant l\'envoi est ignoré', () async {
    await fillAll();
    final gate = Completer<void>();
    repository.gate = gate.future;

    final first = vm.submit();
    expect(vm.isSubmitting, isTrue);
    expect(vm.canSubmit, isFalse);
    await vm.submit();
    gate.complete();
    await first;

    expect(repository.submits, 1);
  });

  test('un échec garde le formulaire et montre le message', () async {
    await fillAll();
    repository.response = Left(NetworkError.unavailable());
    final events = <RessourceViewModelEventType>[];
    vm.onEvent = (type, _) => events.add(type);

    await vm.submit();

    expect(vm.error, NetworkError.unavailable().message);
    expect(vm.canSubmit, isTrue, reason: 'on peut réessayer');
    expect(events, [RessourceViewModelEventType.error]);
  });

  test('modifier un champ efface l\'erreur', () async {
    await fillAll();
    repository.response = Left(NetworkError.unavailable());
    await vm.submit();

    vm.setShopName('Boutique Ama 2');

    expect(vm.error, isNull);
  });
}

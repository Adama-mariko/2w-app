import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/auth/view_model/register_view_model.dart';
import 'package:two_w/features/auth/view_model/splash_view_model.dart';

import '../../support/fake_auth_repository.dart';

void main() {
  group('SplashViewModel', () {
    late FakeAuthRepository repository;
    late SplashViewModel vm;

    setUp(() {
      repository = FakeAuthRepository();
      vm = SplashViewModel(repository: repository);
    });

    test('premier lancement : inscription', () async {
      expect(await vm.resolve(), SplashDestination.register);
    });

    test('compte déjà utilisé sur ce téléphone : connexion', () async {
      repository.accountOnDevice = true;
      expect(await vm.resolve(), SplashDestination.login);
    });

    test('session ouverte : accueil', () async {
      repository.signedIn = true;
      expect(await vm.resolve(), SplashDestination.home);
    });

    test('compte bloqué par l\'admin', () async {
      repository.signedIn = true;
      repository.profileResponse = Right(
        UserProfile.fromJson({...testProfile.toJson(), 'blocked': true}),
      );
      expect(await vm.resolve(), SplashDestination.blocked);
    });

    test('PIN temporaire non changé : retour à la connexion', () async {
      repository.signedIn = true;
      repository.profileResponse = Right(
        UserProfile.fromJson({...testProfile.toJson(), 'mustChangePin': true}),
      );
      expect(await vm.resolve(), SplashDestination.login);
    });

    test('ni réseau ni cache : connexion', () async {
      repository.signedIn = true;
      repository.profileResponse = Left(NetworkError.unavailable());
      expect(await vm.resolve(), SplashDestination.login);
    });
  });

  group('RegisterViewModel', () {
    test('Continuer demande un nom et 8 chiffres', () {
      final vm = RegisterViewModel();
      expect(vm.canContinue, isFalse);

      vm.setName('Kofi Mensah');
      expect(vm.canContinue, isFalse);

      vm.setPhone('90 12 34 56');
      expect(vm.phone, '90123456');
      expect(vm.canContinue, isTrue);

      vm.setPhone('90 12 34');
      expect(vm.canContinue, isFalse);
    });

    test('un nom d\'une lettre est refusé', () {
      final vm = RegisterViewModel()
        ..setName(' K ')
        ..setPhone('90123456');
      expect(vm.canContinue, isFalse);
    });
  });
}

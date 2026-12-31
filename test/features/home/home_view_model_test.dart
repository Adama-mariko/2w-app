import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/preferences/app_preferences.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/view_model/home_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_home_repository.dart';

void main() {
  late FakeAuthRepository auth;
  late FakeHomeRepository home;
  late AppPreferences preferences;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = AppPreferences(await SharedPreferences.getInstance());
    auth = FakeAuthRepository();
    home = FakeHomeRepository();
  });

  HomeViewModel build() =>
      HomeViewModel(auth: auth, home: home, preferences: preferences);

  UserProfile profile({int balance = 0}) =>
      UserProfile.fromJson({...testProfile.toJson(), 'balance': balance});

  test('avant le chargement : rien n\'est chargé', () {
    expect(build().hasLoaded, isFalse);
  });

  test('client sans demande : état « client » et solde à 0', () async {
    final vm = build();
    await vm.load();

    expect(vm.hasLoaded, isTrue);
    expect(vm.accountState, HomeAccountState.client);
    expect(vm.hasZeroBalance, isTrue);
    expect(vm.isOffline, isFalse);
  });

  test('demande en attente : état « en attente »', () async {
    home.merchantResponse = const Right(
      MerchantInfo(status: MerchantStatus.pending, shopName: 'Boutique Ama'),
    );
    final vm = build();
    await vm.load();

    expect(vm.accountState, HomeAccountState.merchantPending);
  });

  test('marchand validé : état « validé »', () async {
    home.merchantResponse = const Right(
      MerchantInfo(
        status: MerchantStatus.validated,
        shopName: 'Boutique Ama',
        merchantCode: '2W-WW001',
      ),
    );
    auth.profileResponse = Right(profile(balance: 1500));
    final vm = build();
    await vm.load();

    expect(vm.accountState, HomeAccountState.merchantValidated);
    expect(vm.hasZeroBalance, isFalse);
  });

  test('demande refusée ou suspendue : on retombe sur « client »', () async {
    for (final status in [MerchantStatus.rejected, MerchantStatus.suspended]) {
      home.merchantResponse = Right(
        MerchantInfo(status: status, shopName: 'X'),
      );
      final vm = build();
      await vm.load();
      expect(vm.accountState, HomeAccountState.client, reason: status.name);
    }
  });

  test(
    'une lecture qui échoue marque « hors ligne » sans tout perdre',
    () async {
      home.unreadResponse = Left(NetworkError.unavailable());
      auth.profileResponse = Right(profile(balance: 700));
      final vm = build();
      await vm.load();

      expect(vm.isOffline, isTrue);
      expect(vm.profile?.balance, 700);
      expect(vm.hasLoaded, isTrue);
    },
  );

  test('le solde est masqué par défaut et le choix est retenu', () async {
    final vm = build();
    expect(vm.balanceHidden, isTrue);

    await vm.toggleBalance();
    expect(vm.balanceHidden, isFalse);
    expect(build().balanceHidden, isFalse);

    await vm.toggleBalance();
    expect(build().balanceHidden, isTrue);
  });

  test('recharger relit les données (retour dans l\'app)', () async {
    final vm = build();
    await vm.load();
    await vm.load();

    expect(home.loads, 2);
  });
}

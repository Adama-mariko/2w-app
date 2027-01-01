import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/common/view_models/base_view_model.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/pay/models/merchant_preview.dart';
import 'package:two_w/features/pay/models/payment_draft.dart';
import 'package:two_w/features/pay/view_model/amount_view_model.dart';
import 'package:two_w/features/pay/view_model/confirm_payment_view_model.dart';
import 'package:two_w/features/pay/view_model/enter_merchant_id_view_model.dart';
import 'package:two_w/features/pay/view_model/scan_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_pay_repository.dart';

const _notFound = NetworkError(
  id: 'merchant_not_found',
  message: 'Marchand introuvable.',
);

void main() {
  late FakePayRepository repository;

  setUp(() => repository = FakePayRepository());

  group('Saisie de l\'ID', () {
    EnterMerchantIdViewModel build() => EnterMerchantIdViewModel(
      repository: repository,
      debounce: Duration.zero,
    );

    test('la boutique s\'affiche dès 3 chiffres', () async {
      final vm = build()..setDigits('001');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(repository.lookups, ['2W-WW001']);
      expect(vm.preview, boutiqueAma);
    });

    test('rien n\'est cherché avant 3 chiffres', () async {
      final vm = build()..setDigits('01');
      await Future<void>.delayed(Duration.zero);

      expect(repository.lookups, isEmpty);
      expect(vm.canContinue, isFalse);
      expect(vm.merchantCode, isNull);
    });

    test('ne garde que les chiffres, 6 au plus', () {
      final vm = build()..setDigits('ab1c2-3 4567890');

      expect(vm.digits, '123456');
    });

    test('ID inconnu : « introuvable », pas de boutique', () async {
      repository.lookupResponse = const Left(_notFound);
      final vm = build()..setDigits('099');
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(vm.notFound, isTrue);
      expect(vm.preview, isNull);
    });

    test('un résultat périmé est ignoré si la saisie a changé', () async {
      final gate = Completer<void>();
      final slow = _SlowPayRepository(gate.future);
      final vm = EnterMerchantIdViewModel(
        repository: slow,
        debounce: Duration.zero,
      )..setDigits('001');
      await Future<void>.delayed(Duration.zero);
      vm.setDigits('002');
      gate.complete();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);

      expect(vm.preview?.merchantCode, isNot('2W-WW001'));
    });

    test('un marchand récent remplit l\'ID et la boutique', () {
      repository.recents = [boutiqueAma];
      final vm = build()..useRecent(boutiqueAma);

      expect(vm.digits, '001');
      expect(vm.preview, boutiqueAma);
      expect(vm.recents, [boutiqueAma]);
    });

    test(
      '« Continuer » utilise la boutique déjà trouvée sans nouvelle recherche',
      () async {
        final vm = build()..useRecent(boutiqueAma);
        final events = <RessourceViewModelEventType>[];
        vm.onEvent = (type, _) => events.add(type);

        await vm.submit();

        expect(repository.lookups, isEmpty);
        expect(events, [RessourceViewModelEventType.success]);
      },
    );

    test(
      '« Continuer » cherche la boutique si elle n\'est pas encore connue',
      () async {
        final vm = EnterMerchantIdViewModel(
          repository: repository,
          debounce: const Duration(hours: 1),
        )..setDigits('001');
        final events = <RessourceViewModelEventType>[];
        vm.onEvent = (type, _) => events.add(type);

        await vm.submit();

        expect(repository.lookups, ['2W-WW001']);
        expect(vm.preview, boutiqueAma);
        expect(events, [RessourceViewModelEventType.success]);
        vm.dispose();
      },
    );

    test('« Continuer » avec un ID inconnu signale l\'erreur', () async {
      repository.lookupResponse = const Left(_notFound);
      final vm = EnterMerchantIdViewModel(
        repository: repository,
        debounce: const Duration(hours: 1),
      )..setDigits('099');
      NetworkError? received;
      vm.onEvent = (_, error) => received = error;

      await vm.submit();

      expect(received?.id, 'merchant_not_found');
      expect(vm.notFound, isTrue);
      vm.dispose();
    });
  });

  group('Scanner', () {
    test('un QR 2W valide trouve la boutique', () async {
      final vm = ScanViewModel(repository: repository);
      final events = <RessourceViewModelEventType>[];
      vm.onEvent = (type, _) => events.add(type);

      await vm.handle('2W-WW001');

      expect(vm.preview, boutiqueAma);
      expect(events, [RessourceViewModelEventType.success]);
    });

    test('un QR code étranger est refusé sans appeler l\'API', () async {
      final vm = ScanViewModel(repository: repository);
      NetworkError? received;
      vm.onEvent = (_, error) => received = error;

      await vm.handle('https://exemple.com');

      expect(repository.lookups, isEmpty);
      expect(received?.id, 'invalid_qr');
    });

    test('les détections répétées du même QR sont ignorées', () async {
      final vm = ScanViewModel(repository: repository);
      var events = 0;
      vm.onEvent = (_, _) => events++;

      await vm.handle('2W-WW001');
      await vm.handle('2W-WW001');
      await vm.handle('2W-WW001');

      expect(repository.lookups.length, 1);
      expect(events, 1);
      vm.resume();
      await vm.handle('2W-WW001');
      expect(repository.lookups.length, 2);
    });

    test('marchand introuvable : l\'erreur est transmise', () async {
      repository.lookupResponse = const Left(_notFound);
      final vm = ScanViewModel(repository: repository);
      NetworkError? received;
      vm.onEvent = (_, error) => received = error;

      await vm.handle('2W-WW099');

      expect(received?.id, 'merchant_not_found');
    });
  });

  group('Montant', () {
    late FakeAuthRepository auth;
    late AmountViewModel vm;

    setUp(() {
      auth = FakeAuthRepository();
      vm = AmountViewModel(auth: auth);
    });

    test('saisie chiffre par chiffre', () {
      vm
        ..addDigit('5')
        ..addDigit('0')
        ..addDigit('0')
        ..addDigit('0');

      expect(vm.amount, 5000);
      expect(vm.canContinue, isTrue);
    });

    test('le 0 initial et « 000 » sans chiffre ne font rien', () {
      vm
        ..addDigit('0')
        ..addThousands();

      expect(vm.amount, 0);
      expect(vm.canContinue, isFalse);
    });

    test('« 000 » ajoute trois zéros', () {
      vm
        ..addDigit('5')
        ..addThousands();

      expect(vm.amount, 5000);
    });

    test('effacer retire le dernier chiffre', () {
      vm
        ..addDigit('1')
        ..addDigit('2')
        ..delete();

      expect(vm.amount, 1);
      vm.delete();
      vm.delete();
      expect(vm.amount, 0);
    });

    test('montants rapides', () {
      expect(AmountViewModel.quickAmounts, [1000, 2000, 5000, 10000]);
      vm.setQuick(10000);

      expect(vm.amount, 10000);
    });

    test('9 chiffres au plus', () {
      for (var i = 0; i < 12; i++) {
        vm.addDigit('9');
      }

      expect(vm.amount, 999999999);
    });

    test('le solde affiché vient du compte', () async {
      auth.profileResponse = Right(
        UserProfile.fromJson({...testProfile.toJson(), 'balance': 20000}),
      );
      expect(vm.balance, isNull);

      await vm.loadBalance();

      expect(vm.balance, 20000);
    });

    test(
      'sans réseau ni cache, pas de solde affiché (jamais inventé)',
      () async {
        auth.profileResponse = Left(NetworkError.unavailable());

        await vm.loadBalance();

        expect(vm.balance, isNull);
      },
    );
  });

  group('Confirmation et PIN', () {
    const draft = PaymentDraft(
      merchant: boutiqueAma,
      amount: 5000,
      balance: 20000,
    );

    ConfirmPaymentViewModel build({String Function()? keyFactory}) =>
        ConfirmPaymentViewModel(
          repository: repository,
          draft: draft,
          keyFactory: keyFactory ?? () => 'KEY-1234567890123456',
        );

    Future<void> enter(ConfirmPaymentViewModel vm, String pin) async {
      for (final digit in pin.split('')) {
        vm.addDigit(digit);
      }
      await Future<void>.delayed(Duration.zero);
    }

    test('solde après paiement (affichage)', () {
      expect(build().balanceAfter, 15000);
    });

    test('pas de solde connu : pas de « solde après »', () {
      final vm = ConfirmPaymentViewModel(
        repository: repository,
        draft: const PaymentDraft(merchant: boutiqueAma, amount: 5000),
      );

      expect(vm.balanceAfter, isNull);
    });

    test('le paiement part dès le 4e chiffre avec le bon contenu', () async {
      final vm = build();
      final events = <RessourceViewModelEventType>[];
      vm.onEvent = (type, _) => events.add(type);

      await enter(vm, '1234');

      expect(repository.payCalls, [
        {
          'merchantCode': '2W-WW001',
          'amount': 5000,
          'pin': '1234',
          'idempotencyKey': 'KEY-1234567890123456',
        },
      ]);
      expect(events, [RessourceViewModelEventType.success]);
      expect(vm.receipt, testReceipt);
    });

    test('rien ne part avant le 4e chiffre', () async {
      final vm = build();
      await enter(vm, '123');

      expect(repository.payCalls, isEmpty);
    });

    test(
      'le bouton se bloque : un seul paiement même si on tape encore',
      () async {
        final gate = Completer<void>();
        repository.payGate = gate.future;
        final vm = build();

        await enter(vm, '1234');
        expect(vm.isPaying, isTrue);
        vm
          ..addDigit('9')
          ..addDigit('9')
          ..delete();
        gate.complete();
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);

        expect(repository.payCalls.length, 1);
        expect(vm.isPaying, isFalse);
      },
    );

    test('le PIN est effacé de la mémoire après l\'envoi', () async {
      final vm = build();
      await enter(vm, '1234');

      expect(vm.pin, isEmpty);
    });

    test(
      'la boutique est retenue dans les récents après un paiement réussi',
      () async {
        final vm = build();
        await enter(vm, '1234');

        expect(repository.remembered, [boutiqueAma]);
      },
    );

    test(
      'refus du serveur : erreur transmise, rien de retenu, on peut recommencer',
      () async {
        repository.payResponse = const Left(
          NetworkError(
            id: 'pin_incorrect',
            message: 'Faux.',
            extras: {'attemptsLeft': 2},
          ),
        );
        final vm = build();
        NetworkError? received;
        vm.onEvent = (_, error) => received = error;

        await enter(vm, '0000');

        expect(received?.id, 'pin_incorrect');
        expect(repository.remembered, isEmpty);
        expect(vm.isPaying, isFalse);
        expect(vm.pin, isEmpty);

        repository.payResponse = null;
        await enter(vm, '1234');
        expect(repository.payCalls.length, 2);
        expect(
          repository.payCalls.first['idempotencyKey'],
          repository.payCalls.last['idempotencyKey'],
          reason: 'même demande : rejouable sans double débit',
        );
      },
    );

    test('chaque écran de confirmation a sa propre clé', () {
      final a = ConfirmPaymentViewModel(repository: repository, draft: draft);
      final b = ConfirmPaymentViewModel(repository: repository, draft: draft);

      expect(a.idempotencyKey, isNot(b.idempotencyKey));
    });
  });
}

/// Un dépôt dont la première recherche traîne, pour tester les résultats périmés.
class _SlowPayRepository extends FakePayRepository {
  _SlowPayRepository(this._gate);

  final Future<void> _gate;
  bool _first = true;

  @override
  Future<Either<NetworkError, MerchantPreview>> lookupMerchant(
    String merchantCode,
  ) async {
    if (_first) {
      _first = false;
      await _gate;
    }
    return Right(
      MerchantPreview(
        merchantCode: merchantCode,
        shopName: 'Boutique $merchantCode',
      ),
    );
  }
}

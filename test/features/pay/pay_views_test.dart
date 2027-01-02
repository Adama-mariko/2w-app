import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/pay/models/merchant_preview.dart';
import 'package:two_w/features/pay/models/payment_draft.dart';
import 'package:two_w/features/pay/view/amount_view.dart';
import 'package:two_w/features/pay/view/confirm_view.dart';
import 'package:two_w/features/pay/view/enter_merchant_id_view.dart';
import 'package:two_w/features/pay/view/scan_view.dart';
import 'package:two_w/features/pay/view_model/amount_view_model.dart';
import 'package:two_w/features/pay/view_model/confirm_payment_view_model.dart';
import 'package:two_w/features/pay/view_model/enter_merchant_id_view_model.dart';
import 'package:two_w/features/pay/view_model/scan_view_model.dart';

import '../../support/fake_auth_repository.dart';
import '../../support/fake_pay_repository.dart';
import '../../support/pay_test_app.dart';

const _nbsp = '\u00A0';

void main() {
  late FakePayRepository repository;

  setUp(() => repository = FakePayRepository());

  group('Scanner (écrans 10 et 37)', () {
    ValueChanged<String>? sendCode;
    VoidCallback? denyCamera;

    Widget scanView() => ScanView(
      viewModel: ScanViewModel(repository: repository),
      scannerBuilder: (context, onCode, onDenied) {
        sendCode = onCode;
        denyCamera = onDenied;
        return const ColoredBox(color: Colors.black);
      },
    );

    testWidgets('écran 10 : titre, consigne et accès à la saisie d\'ID', (
      tester,
    ) async {
      await pumpPayApp(tester, scanView());

      expect(find.text('Scanner pour payer'), findsOneWidget);
      expect(
        find.text('Placez le QR code du marchand dans le cadre'),
        findsOneWidget,
      );
      expect(find.text("Saisir l'ID marchand"), findsOneWidget);
    });

    testWidgets('un QR 2W valide ouvre l\'écran du montant avec la boutique', (
      tester,
    ) async {
      final log = await pumpPayApp(tester, scanView());

      sendCode!('2W-WW001');
      await tester.pumpAndSettle();

      final draft = log.arguments[Routes.payAmount] as PaymentDraft;
      expect(draft.merchant, boutiqueAma);
      expect(draft.amount, 0);
    });

    testWidgets('marchand introuvable : écran 34 avec l\'ID lu', (
      tester,
    ) async {
      repository.lookupResponse = const Left(
        NetworkError(id: 'merchant_not_found', message: 'x'),
      );
      final log = await pumpPayApp(tester, scanView());

      sendCode!('2W-WW099');
      await tester.pumpAndSettle();

      expect(log.arguments[Routes.payMerchantNotFound], '2W-WW099');
    });

    testWidgets('QR étranger : message, on reste sur le scanner', (
      tester,
    ) async {
      final log = await pumpPayApp(tester, scanView());

      sendCode!('https://exemple.com');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text("Ce QR code n'est pas un QR code 2W."), findsOneWidget);
      expect(log.visited, isEmpty);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('écran 37 : caméra refusée, on propose la saisie d\'ID', (
      tester,
    ) async {
      await pumpPayApp(tester, scanView());

      denyCamera!();
      await tester.pumpAndSettle();

      expect(find.text('Accès à la caméra refusé'), findsOneWidget);
      expect(
        find.text('Autoriser la caméra dans les réglages'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('scan_enter_id')), findsOneWidget);
      expect(
        find.text('Placez le QR code du marchand dans le cadre'),
        findsNothing,
      );
    });

    testWidgets('« Saisir l\'ID marchand » ouvre la saisie', (tester) async {
      final log = await pumpPayApp(tester, scanView());

      await tester.tap(find.byKey(const ValueKey('scan_enter_id')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.payEnterId]);
    });
  });

  group('Saisie de l\'ID (écran 11)', () {
    Widget enterView() => EnterMerchantIdView(
      viewModel: EnterMerchantIdViewModel(
        repository: repository,
        debounce: Duration.zero,
      ),
    );

    testWidgets('la boutique s\'affiche aussitôt avec « Marchand vérifié »', (
      tester,
    ) async {
      await pumpPayApp(tester, enterView());

      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '001',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('merchant_preview')), findsOneWidget);
      expect(find.text('Boutique Ama'), findsOneWidget);
      expect(find.text('Grand Marché · Marchand vérifié'), findsOneWidget);
      expect(find.text('BA'), findsOneWidget);
    });

    testWidgets('« Continuer » est inactif avant 3 chiffres', (tester) async {
      await pumpPayApp(tester, enterView());

      bool enabled() =>
          tester
              .widget<FilledButton>(find.byKey(const ValueKey('continue')))
              .onPressed !=
          null;

      expect(enabled(), isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '00',
      );
      await tester.pump();
      expect(enabled(), isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '001',
      );
      await tester.pumpAndSettle();
      expect(enabled(), isTrue);
    });

    testWidgets('ID inconnu : message sous le champ', (tester) async {
      repository.lookupResponse = const Left(
        NetworkError(id: 'merchant_not_found', message: 'x'),
      );
      await pumpPayApp(tester, enterView());

      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '099',
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('id_not_found')), findsOneWidget);
      expect(find.byKey(const ValueKey('merchant_preview')), findsNothing);
    });

    testWidgets('« Continuer » ouvre le montant avec la boutique', (
      tester,
    ) async {
      final log = await pumpPayApp(tester, enterView());
      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '001',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('continue')));
      await tester.pumpAndSettle();

      expect(
        (log.arguments[Routes.payAmount] as PaymentDraft).merchant,
        boutiqueAma,
      );
    });

    testWidgets('« Continuer » sur un ID inconnu ouvre l\'écran 34', (
      tester,
    ) async {
      repository.lookupResponse = const Left(
        NetworkError(id: 'merchant_not_found', message: 'x'),
      );
      final log = await pumpPayApp(tester, enterView());
      await tester.enterText(
        find.byKey(const ValueKey('merchant_id_field')),
        '099',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('continue')));
      await tester.pumpAndSettle();

      expect(log.arguments[Routes.payMerchantNotFound], '2W-WW099');
    });

    testWidgets('les marchands récents sont proposés et remplissent l\'ID', (
      tester,
    ) async {
      repository.recents = [
        boutiqueAma,
        const MerchantPreview(
          merchantCode: '2W-WW004',
          shopName: 'Chez Mama Afi',
        ),
      ];
      await pumpPayApp(tester, enterView());

      expect(find.text('Récents'), findsOneWidget);
      expect(find.text('Chez Mama Afi'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('recent_2W-WW004')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('merchant_preview')), findsOneWidget);
    });

    testWidgets('sans récents, pas de rubrique « Récents »', (tester) async {
      await pumpPayApp(tester, enterView());

      expect(find.text('Récents'), findsNothing);
    });
  });

  group('Montant (écran 12)', () {
    late FakeAuthRepository auth;

    setUp(() {
      auth = FakeAuthRepository()
        ..profileResponse = Right(
          UserProfile.fromJson({...testProfile.toJson(), 'balance': 20000}),
        );
    });

    Widget amountView() => AmountView(
      draft: const PaymentDraft(merchant: boutiqueAma),
      viewModel: AmountViewModel(auth: auth),
    );

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.tap(find.byKey(ValueKey('amount_key_$key')));
      await tester.pump();
    }

    testWidgets('boutique, solde disponible et montants rapides', (
      tester,
    ) async {
      await pumpPayApp(tester, amountView());

      expect(find.text('Boutique Ama'), findsOneWidget);
      expect(find.text('2W-WW001 · Grand Marché'), findsOneWidget);
      expect(
        find.text('Solde disponible 20${_nbsp}000${_nbsp}FCFA'),
        findsOneWidget,
      );
      for (final quick in [
        '1${_nbsp}000',
        '2${_nbsp}000',
        '5${_nbsp}000',
        '10${_nbsp}000',
      ]) {
        expect(find.text(quick), findsOneWidget);
      }
    });

    testWidgets('saisie au clavier : 5, puis 000 donne 5 000 FCFA', (
      tester,
    ) async {
      await pumpPayApp(tester, amountView());

      await tapKey(tester, '5');
      await tapKey(tester, '000');

      expect(find.text('5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
    });

    testWidgets('un montant rapide remplit le montant', (tester) async {
      await pumpPayApp(tester, amountView());

      await tester.tap(find.byKey(const ValueKey('quick_10000')));
      await tester.pump();

      expect(find.text('10${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
    });

    testWidgets('« Continuer » est inactif à 0', (tester) async {
      await pumpPayApp(tester, amountView());

      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('continue')))
            .onPressed,
        isNull,
      );
    });

    testWidgets('« Continuer » ouvre la confirmation avec montant et solde', (
      tester,
    ) async {
      final log = await pumpPayApp(tester, amountView());
      await tapKey(tester, '5');
      await tapKey(tester, '000');

      await tester.tap(find.byKey(const ValueKey('continue')));
      await tester.pumpAndSettle();

      final draft = log.arguments[Routes.payConfirm] as PaymentDraft;
      expect(draft.amount, 5000);
      expect(draft.balance, 20000);
      expect(draft.merchant, boutiqueAma);
    });

    testWidgets('écran de 320 px sur 569 : aucun débordement', (tester) async {
      await pumpPayApp(tester, amountView(), size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });

  group('Confirmation et PIN (écran 13)', () {
    const draft = PaymentDraft(
      merchant: boutiqueAma,
      amount: 5000,
      balance: 20000,
    );

    Widget confirmView() => ConfirmView(
      draft: draft,
      viewModel: ConfirmPaymentViewModel(
        repository: repository,
        draft: draft,
        keyFactory: () => 'KEY-1234567890123456',
      ),
    );

    Future<void> typePin(WidgetTester tester, String pin) async {
      for (var i = 1; i <= pin.length; i++) {
        await tester.enterText(
          find.byKey(const ValueKey('pin_input')),
          pin.substring(0, i),
        );
        await tester.pump();
      }
    }

    testWidgets('récapitulatif : montant, boutique, ID, frais, solde après', (
      tester,
    ) async {
      await pumpPayApp(tester, confirmView());

      expect(find.text('Vous allez payer'), findsOneWidget);
      expect(find.text('5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('À'), findsOneWidget);
      expect(find.text('Boutique Ama'), findsOneWidget);
      expect(find.text('2W-WW001'), findsOneWidget);
      expect(find.text('0 FCFA'), findsOneWidget);
      expect(find.text('15${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Validez avec votre PIN'), findsOneWidget);
    });

    testWidgets(
      'PIN complet : paiement puis écran « Paiement réussi » avec le reçu',
      (tester) async {
        final log = await pumpPayApp(tester, confirmView());

        await typePin(tester, '1234');
        await tester.pumpAndSettle();

        expect(repository.payCalls.length, 1);
        expect(log.arguments[Routes.paySuccess], testReceipt);
      },
    );

    testWidgets('PIN incorrect : écran 29 avec les essais restants', (
      tester,
    ) async {
      repository.payResponse = const Left(
        NetworkError(
          id: 'pin_incorrect',
          message: 'x',
          extras: {'attemptsLeft': 2},
        ),
      );
      final log = await pumpPayApp(tester, confirmView());

      await typePin(tester, '0000');
      await tester.pumpAndSettle();

      expect(log.arguments[Routes.pinIncorrect], 2);
    });

    testWidgets('solde insuffisant : écran 31', (tester) async {
      repository.payResponse = const Left(
        NetworkError(
          id: 'insufficient_funds',
          message: 'x',
          extras: {'amount': 5000, 'balance': 1000},
        ),
      );
      final log = await pumpPayApp(tester, confirmView());

      await typePin(tester, '1234');
      await tester.pumpAndSettle();

      expect(log.arguments[Routes.payInsufficient], {
        'amount': 5000,
        'balance': 1000,
      });
    });

    testWidgets('réseau coupé : écran 36 « Connexion perdue »', (tester) async {
      repository.payResponse = Left(NetworkError.unavailable());
      final log = await pumpPayApp(tester, confirmView());

      await typePin(tester, '1234');
      await tester.pumpAndSettle();

      expect(log.arguments[Routes.payUncertain], {
        'amount': 5000,
        'merchant': 'Boutique Ama',
      });
    });

    testWidgets('erreur sans écran dédié : le message s\'affiche ici', (
      tester,
    ) async {
      repository.payResponse = const Left(
        NetworkError(id: 'autre', message: 'Quelque chose a échoué.'),
      );
      await pumpPayApp(tester, confirmView());

      await typePin(tester, '1234');
      await tester.pumpAndSettle();

      expect(find.text('Quelque chose a échoué.'), findsOneWidget);
    });

    testWidgets('pendant le paiement, le clavier est bloqué', (tester) async {
      final gate = Completer<void>();
      repository.payGate = gate.future;
      await pumpPayApp(tester, confirmView());

      await typePin(tester, '1234');
      expect(find.byKey(const ValueKey('paying')), findsOneWidget);
      await typePin(tester, '99');
      gate.complete();
      await tester.pumpAndSettle();

      expect(repository.payCalls.length, 1);
    });

    testWidgets('écran de 320 px sur 569 : aucun débordement', (tester) async {
      await pumpPayApp(tester, confirmView(), size: const Size(480, 854));

      expect(tester.takeException(), isNull);
    });
  });
}

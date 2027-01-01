import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/features/pay/models/payment_receipt.dart';
import 'package:two_w/features/pay/receipt_pdf.dart';
import 'package:two_w/features/pay/view/pay_error_views.dart';
import 'package:two_w/features/pay/view/payment_success_view.dart';

import '../../support/fake_pay_repository.dart';
import '../../support/pay_test_app.dart';

const _nbsp = '\u00A0';

void main() {
  group('Reçu PDF', () {
    test('produit un vrai PDF', () async {
      final bytes = await buildReceiptPdf(testReceipt);

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(500));
    });

    test('accepte les accents et les noms longs', () async {
      final receipt = PaymentReceipt(
        transactionId: 't',
        reference: 'TX1',
        amount: 1234567,
        payerName: 'Adjoa Ékué Mawuéna Koffi-Agbéko',
        merchantName: 'Boutique « Chez Mama Afi » · Grand Marché',
        merchantCode: '2W-WW001',
        newBalance: 0,
        createdAt: DateTime.utc(2027, 1, 1),
      );

      expect(await buildReceiptPdf(receipt), isNotEmpty);
    });
  });

  group('Paiement réussi (écran 14)', () {
    testWidgets(
      'reçu complet : payeur, marchand, date, référence, nouveau solde',
      (tester) async {
        await pumpPayApp(tester, PaymentSuccessView(receipt: testReceipt));

        expect(find.text('Paiement réussi'), findsOneWidget);
        expect(find.text('5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
        expect(find.text('Kofi Mensah'), findsOneWidget);
        expect(find.text('Boutique Ama'), findsOneWidget);
        expect(find.text('2W-WW001'), findsOneWidget);
        expect(find.text('21/12/2026 · 10:42'), findsOneWidget);
        expect(find.text('TX8F3A21'), findsOneWidget);
        expect(find.text('15${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      },
    );

    testWidgets('« Terminé » ramène à l\'accueil', (tester) async {
      final log = await pumpPayApp(
        tester,
        PaymentSuccessView(receipt: testReceipt),
      );

      await tester.tap(find.byKey(const ValueKey('done')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.home]);
    });

    testWidgets('« Télécharger le reçu » partage ce reçu, une fois à la fois', (
      tester,
    ) async {
      final shared = <PaymentReceipt>[];
      await pumpPayApp(
        tester,
        PaymentSuccessView(
          receipt: testReceipt,
          shareReceipt: (receipt) async => shared.add(receipt),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('download_receipt')),
      );
      await tester.tap(find.byKey(const ValueKey('download_receipt')));
      await tester.pumpAndSettle();

      expect(shared, [testReceipt]);
    });

    testWidgets('si le reçu ne peut pas être créé : message clair', (
      tester,
    ) async {
      await pumpPayApp(
        tester,
        PaymentSuccessView(
          receipt: testReceipt,
          shareReceipt: (_) async => throw Exception('disque plein'),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('download_receipt')),
      );
      await tester.tap(find.byKey(const ValueKey('download_receipt')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('receipt_error')), findsOneWidget);
    });

    testWidgets(
      '« retour » du téléphone ramène à l\'accueil, jamais à la confirmation',
      (tester) async {
        final log = await pumpPayApp(
          tester,
          PaymentSuccessView(receipt: testReceipt),
        );

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(log.visited, [Routes.home]);
      },
    );
  });

  group('Écrans d\'erreur', () {
    testWidgets('31 · solde insuffisant', (tester) async {
      await pumpPayApp(
        tester,
        const InsufficientFundsView(amount: 25000, balance: 20000),
      );

      expect(find.text('Solde insuffisant'), findsOneWidget);
      expect(
        find.text('Votre solde ne suffit pas pour ce paiement.'),
        findsOneWidget,
      );
      expect(find.text('25${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('20${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Modifier le montant'), findsOneWidget);
      expect(find.text("Retour à l'accueil"), findsOneWidget);
    });

    testWidgets('32 · montant trop élevé', (tester) async {
      await pumpPayApp(
        tester,
        const AmountTooHighView(amount: 150000, max: 100000),
      );

      expect(find.text('Montant trop élevé'), findsOneWidget);
      expect(
        find.text(
          'Un paiement ne peut pas dépasser 100${_nbsp}000${_nbsp}FCFA.',
        ),
        findsOneWidget,
      );
      expect(find.text('150${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('Maximum par paiement'), findsOneWidget);
    });

    testWidgets('33 · plafond mensuel : ce qu\'il reste et la remise à zéro', (
      tester,
    ) async {
      await pumpPayApp(
        tester,
        MonthlyCapView(
          paid: 488000,
          max: 500000,
          remaining: 12000,
          now: () => DateTime.utc(2026, 12, 21),
        ),
      );

      expect(find.text('Plafond mensuel atteint'), findsOneWidget);
      expect(
        find.text('Il vous reste 12${_nbsp}000${_nbsp}FCFA ce mois-ci.'),
        findsOneWidget,
      );
      expect(find.text('488${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
      expect(find.text('1er janvier'), findsOneWidget);
    });

    testWidgets(
      '34 · marchand introuvable : propose un autre ID ou le scanner',
      (tester) async {
        final log = await pumpPayApp(
          tester,
          const MerchantNotFoundView(code: '2W-WW099'),
        );

        expect(find.text('Marchand introuvable'), findsOneWidget);
        expect(find.textContaining("à l'ID 2W-WW099"), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('enter_other_id')));
        await tester.pumpAndSettle();
        expect(log.visited, [Routes.payEnterId]);
      },
    );

    testWidgets('34 · « Scanner un QR code » rouvre le scanner', (
      tester,
    ) async {
      final log = await pumpPayApp(
        tester,
        const MerchantNotFoundView(code: '2W-WW099'),
      );

      await tester.tap(find.byKey(const ValueKey('scan_again')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.payScan]);
    });

    testWidgets(
      '36 · connexion perdue : vérifier l\'historique avant de réessayer',
      (tester) async {
        final log = await pumpPayApp(
          tester,
          const UncertainPaymentView(amount: 5000, merchant: 'Boutique Ama'),
        );

        expect(find.text('Connexion perdue'), findsOneWidget);
        expect(
          find.text("Nous n'avons pas pu confirmer votre paiement."),
          findsOneWidget,
        );
        expect(
          find.textContaining('pour ne pas payer deux fois'),
          findsOneWidget,
        );
        expect(find.text('5${_nbsp}000${_nbsp}FCFA'), findsOneWidget);
        expect(find.text('Boutique Ama'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('retry_later')));
        await tester.pumpAndSettle();
        expect(log.visited, [Routes.home]);
      },
    );

    testWidgets('36 · « Voir mon historique » ouvre l\'onglet Historique', (
      tester,
    ) async {
      final log = await pumpPayApp(
        tester,
        const UncertainPaymentView(amount: 5000, merchant: 'Boutique Ama'),
      );

      await tester.tap(find.byKey(const ValueKey('see_history')));
      await tester.pumpAndSettle();

      expect(log.visited, [Routes.home]);
      expect(log.arguments[Routes.home], 1);
    });

    testWidgets('les arguments de navigation sont relus sans planter', (
      tester,
    ) async {
      final view = InsufficientFundsView.fromArguments({
        'amount': 10,
        'balance': 5,
      });
      expect((view.amount, view.balance), (10, 5));

      final empty = AmountTooHighView.fromArguments(null);
      expect((empty.amount, empty.max), (0, 0));

      final cap = MonthlyCapView.fromArguments({
        'paid': 1,
        'max': 2,
        'remaining': 1,
      });
      expect((cap.paid, cap.max, cap.remaining), (1, 2, 1));

      final uncertain = UncertainPaymentView.fromArguments(null);
      expect(uncertain.merchant, '');
    });

    testWidgets('« Modifier le montant » revient à l\'écran du montant', (
      tester,
    ) async {
      await pumpPayApp(tester, const Scaffold(body: Text('racine')));
      // Pile : racine > montant > confirmation > erreur.
      unawaited(Get.toNamed<void>(Routes.payAmount));
      await tester.pumpAndSettle();
      unawaited(Get.toNamed<void>(Routes.payConfirm));
      await tester.pumpAndSettle();
      unawaited(
        Get.to<void>(() => const InsufficientFundsView(amount: 1, balance: 0)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edit_amount')));
      await tester.pumpAndSettle();

      expect(find.text('cible ${Routes.payAmount}'), findsOneWidget);
    });
  });
}

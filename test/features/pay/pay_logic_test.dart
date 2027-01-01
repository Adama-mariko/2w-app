import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/core/routes/routes.dart';
import 'package:two_w/core/utils/date_format.dart';
import 'package:two_w/core/utils/idempotency_key.dart';
import 'package:two_w/features/pay/models/merchant_code.dart';
import 'package:two_w/features/pay/models/merchant_preview.dart';
import 'package:two_w/features/pay/models/payment_draft.dart';
import 'package:two_w/features/pay/models/payment_receipt.dart';
import 'package:two_w/features/pay/view_model/pay_error_router.dart';

import '../../support/fake_pay_repository.dart';

void main() {
  group('ID marchand', () {
    test('accepte les variantes comme l\'API', () {
      expect(normalizeMerchantCode('2W-WW001'), '2W-WW001');
      expect(normalizeMerchantCode('2wWW001'), '2W-WW001');
      expect(normalizeMerchantCode('2W-WW 001'), '2W-WW001');
      expect(normalizeMerchantCode('  2w-ww0042 '), '2W-WW0042');
    });

    test('refuse ce qui n\'est pas un ID marchand', () {
      expect(normalizeMerchantCode(''), isNull);
      expect(
        normalizeMerchantCode('2W-WW01'),
        isNull,
        reason: '3 chiffres min.',
      );
      expect(
        normalizeMerchantCode('2W-US001'),
        isNull,
        reason: 'ID utilisateur',
      );
      expect(normalizeMerchantCode('hello'), isNull);
    });

    test('le QR code peut contenir l\'ID seul ou noyé dans un texte', () {
      expect(merchantCodeFromQr('2W-WW001'), '2W-WW001');
      expect(
        merchantCodeFromQr('https://2w.app/pay?m=2W-WW007&x=1'),
        '2W-WW007',
      );
      expect(merchantCodeFromQr('2wWW123'), '2W-WW123');
      expect(merchantCodeFromQr('https://exemple.com'), isNull);
    });
  });

  group('clé d\'idempotence', () {
    test('32 caractères du format exigé par l\'API', () {
      final key = newIdempotencyKey();

      expect(key, matches(RegExp(r'^[A-Za-z0-9_-]{16,64}$')));
      expect(key.length, 32);
    });

    test('deux clés ne sont jamais identiques', () {
      expect(newIdempotencyKey(), isNot(newIdempotencyKey()));
    });

    test('déterministe avec un générateur fixé', () {
      expect(newIdempotencyKey(Random(1)), newIdempotencyKey(Random(1)));
    });
  });

  group('écrans d\'erreur', () {
    const draft = PaymentDraft(
      merchant: boutiqueAma,
      amount: 25000,
      balance: 20000,
    );

    NetworkError error(String id, [Map<String, dynamic> extras = const {}]) =>
        NetworkError(id: id, message: 'x', extras: extras);

    test('PIN incorrect : écran 29 avec les essais restants', () {
      final t = payErrorTarget(
        error('pin_incorrect', {'attemptsLeft': 2}),
        draft,
      )!;

      expect(t.route, Routes.pinIncorrect);
      expect(t.arguments, 2);
    });

    test('compte bloqué 15 min : écran 30 avec la fin du blocage', () {
      final t = payErrorTarget(
        error('account_locked', {'lockedUntil': 1700000000000}),
        draft,
      )!;

      expect(t.route, Routes.accountLocked);
      expect(t.arguments, 1700000000000);
    });

    test('compte bloqué par l\'admin : écran 35', () {
      expect(
        payErrorTarget(error('account_blocked'), draft)!.route,
        Routes.accountBlocked,
      );
    });

    test('solde insuffisant : écran 31 avec montant et solde', () {
      final t = payErrorTarget(
        error('insufficient_funds', {'amount': 25000, 'balance': 20000}),
        draft,
      )!;

      expect(t.route, Routes.payInsufficient);
      expect(t.arguments, {'amount': 25000, 'balance': 20000});
    });

    test('montant trop élevé : écran 32', () {
      final t = payErrorTarget(
        error('amount_too_high', {'amount': 150000, 'maxPerPayment': 100000}),
        draft,
      )!;

      expect(t.route, Routes.payTooHigh);
      expect(t.arguments, {'amount': 150000, 'max': 100000});
    });

    test('plafond mensuel : écran 33 avec ce qu\'il reste', () {
      final t = payErrorTarget(
        error('monthly_cap_reached', {
          'paidThisMonth': 488000,
          'maxPerMonth': 500000,
          'remaining': 12000,
        }),
        draft,
      )!;

      expect(t.route, Routes.payMonthlyCap);
      expect(t.arguments, {'paid': 488000, 'max': 500000, 'remaining': 12000});
    });

    test('marchand introuvable : écran 34', () {
      final t = payErrorTarget(error('merchant_not_found'), draft)!;

      expect(t.route, Routes.payMerchantNotFound);
      expect(t.arguments, '2W-WW001');
    });

    test(
      'réseau coupé ou délai dépassé : écran 36, le résultat est incertain',
      () {
        for (final id in [
          NetworkError.networkUnavailableId,
          NetworkError.timeoutId,
        ]) {
          final t = payErrorTarget(error(id), draft)!;
          expect(t.route, Routes.payUncertain, reason: id);
          expect(t.arguments, {'amount': 25000, 'merchant': 'Boutique Ama'});
        }
      },
    );

    test('PIN à changer ou session perdue : retour à la connexion', () {
      expect(
        payErrorTarget(error('pin_change_required'), draft)!.route,
        Routes.login,
      );
      expect(
        payErrorTarget(error('unauthenticated'), draft)!.route,
        Routes.login,
      );
    });

    test('erreur inconnue : pas d\'écran dédié, on affiche le message', () {
      expect(payErrorTarget(error('autre'), draft), isNull);
    });
  });

  group('modèles', () {
    test('initiales de la boutique', () {
      expect(boutiqueAma.initials, 'BA');
      expect(
        const MerchantPreview(merchantCode: 'x', shopName: '').initials,
        '2W',
      );
    });

    test('le reçu se lit depuis la réponse de l\'API', () {
      final receipt = PaymentReceipt.fromMap({
        'transactionId': 'u1_k',
        'reference': 'TX1',
        'amount': 5000,
        'payerName': 'Kofi',
        'merchantName': 'Ama',
        'merchantCode': '2W-WW001',
        'newBalance': 15000,
        'createdAt': 1766313720000,
        'replayed': false,
      });

      expect(receipt.amount, 5000);
      expect(receipt.newBalance, 15000);
      expect(
        receipt.createdAt,
        DateTime.fromMillisecondsSinceEpoch(1766313720000, isUtc: true),
      );
    });
  });

  group('dates du reçu', () {
    test('date et heure à l\'heure de Lomé', () {
      expect(
        formatReceiptDate(DateTime.utc(2026, 12, 21, 10, 42)),
        '21/12/2026 · 10:42',
      );
      expect(
        formatReceiptDate(DateTime.utc(2027, 1, 5, 9, 5)),
        '05/01/2027 · 09:05',
      );
    });

    test('remise à zéro du plafond : le 1er du mois suivant', () {
      expect(formatNextMonthStart(DateTime.utc(2026, 12, 21)), '1er janvier');
      expect(formatNextMonthStart(DateTime.utc(2026, 3, 1)), '1er avril');
    });
  });
}

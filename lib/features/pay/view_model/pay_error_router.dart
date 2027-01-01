import '../../../core/network/network_error.dart';
import '../models/payment_draft.dart';

/// Un nom d'écran et ses arguments.
class PayErrorTarget {
  const PayErrorTarget(this.route, [this.arguments]);

  final String route;
  final Object? arguments;
}

/// Noms des écrans d'erreur du paiement (déclarés dans `Routes`, recopiés ici pour rester purs).
abstract final class PayErrorRoutes {
  static const pinIncorrect = '/pin-incorrect';
  static const accountLocked = '/account-locked';
  static const accountBlocked = '/account-blocked';
  static const login = '/login';
  static const insufficient = '/pay/insufficient';
  static const tooHigh = '/pay/too-high';
  static const monthlyCap = '/pay/monthly-cap';
  static const merchantNotFound = '/pay/merchant-not-found';
  static const uncertain = '/pay/uncertain';
}

int _int(Object? value) => value is num ? value.toInt() : 0;

/// Choisit l'écran d'erreur (maquette : écrans 29 à 36) d'après l'erreur de l'API.
/// `null` : erreur sans écran dédié, la vue affiche simplement le message.
PayErrorTarget? payErrorTarget(NetworkError error, PaymentDraft draft) {
  switch (error.id) {
    case 'pin_incorrect':
      return PayErrorTarget(
        PayErrorRoutes.pinIncorrect,
        _int(error.extras['attemptsLeft']),
      );
    case 'account_locked':
      return PayErrorTarget(
        PayErrorRoutes.accountLocked,
        error.extras['lockedUntil'] is num
            ? _int(error.extras['lockedUntil'])
            : null,
      );
    case 'account_blocked':
      return const PayErrorTarget(PayErrorRoutes.accountBlocked);
    case 'pin_change_required':
    case 'unauthenticated':
      return const PayErrorTarget(PayErrorRoutes.login);
    case 'insufficient_funds':
      return PayErrorTarget(PayErrorRoutes.insufficient, {
        'amount': _int(error.extras['amount'] ?? draft.amount),
        'balance': _int(error.extras['balance']),
      });
    case 'amount_too_high':
      return PayErrorTarget(PayErrorRoutes.tooHigh, {
        'amount': _int(error.extras['amount'] ?? draft.amount),
        'max': _int(error.extras['maxPerPayment']),
      });
    case 'monthly_cap_reached':
      return PayErrorTarget(PayErrorRoutes.monthlyCap, {
        'paid': _int(error.extras['paidThisMonth']),
        'max': _int(error.extras['maxPerMonth']),
        'remaining': _int(error.extras['remaining']),
      });
    case 'merchant_not_found':
      return PayErrorTarget(
        PayErrorRoutes.merchantNotFound,
        draft.merchant.merchantCode,
      );
    // Le réseau a pu couper après l'envoi : on ne sait pas si le paiement est passé.
    case NetworkError.networkUnavailableId:
    case NetworkError.timeoutId:
      return PayErrorTarget(PayErrorRoutes.uncertain, {
        'amount': draft.amount,
        'merchant': draft.merchant.shopName,
      });
  }
  return null;
}

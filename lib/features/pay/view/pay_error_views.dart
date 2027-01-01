import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../../core/utils/date_format.dart';
import '../../merchant/widgets/merchant_status_scaffold.dart';

int _int(Object? value) => value is num ? value.toInt() : 0;

Map<String, dynamic> _map(Object? arguments) =>
    arguments is Map ? Map<String, dynamic>.from(arguments) : const {};

/// Retour à l'écran du montant, par-dessus lequel la confirmation puis l'erreur se sont ouvertes.
void _backToAmount() =>
    Get.until((route) => route.settings.name == Routes.payAmount);

Widget _editAmountButton() => FilledButton(
  key: const ValueKey('edit_amount'),
  onPressed: _backToAmount,
  child: const Text('Modifier le montant'),
);

Widget _homeButton() => TextButton(
  key: const ValueKey('back_home'),
  onPressed: () => offAll(Routes.home),
  child: const Text(
    'Retour à l\'accueil',
    style: TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w700,
    ),
  ),
);

/// Écran 31 : « Solde insuffisant ».
class InsufficientFundsView extends StatelessWidget {
  const InsufficientFundsView({
    required this.amount,
    required this.balance,
    super.key,
  });

  factory InsufficientFundsView.fromArguments(Object? arguments) {
    final data = _map(arguments);
    return InsufficientFundsView(
      amount: _int(data['amount']),
      balance: _int(data['balance']),
    );
  }

  final int amount;
  final int balance;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.close_rounded,
      iconColor: AppColors.debit,
      title: 'Solde insuffisant',
      actions: [_editAmountButton(), const SizedBox(height: 8), _homeButton()],
      children: [
        const StatusParagraph('Votre solde ne suffit pas pour ce paiement.'),
        InfoCard(
          children: [
            InfoRow(label: 'Montant demandé', value: formatFcfa(amount)),
            InfoRow(label: 'Solde disponible', value: formatFcfa(balance)),
          ],
        ),
      ],
    );
  }
}

/// Écran 32 : « Montant trop élevé » (plafond par paiement, contrôlé côté serveur).
class AmountTooHighView extends StatelessWidget {
  const AmountTooHighView({required this.amount, required this.max, super.key});

  factory AmountTooHighView.fromArguments(Object? arguments) {
    final data = _map(arguments);
    return AmountTooHighView(
      amount: _int(data['amount']),
      max: _int(data['max']),
    );
  }

  final int amount;
  final int max;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.close_rounded,
      iconColor: AppColors.debit,
      title: 'Montant trop élevé',
      actions: [_editAmountButton()],
      children: [
        StatusParagraph('Un paiement ne peut pas dépasser ${formatFcfa(max)}.'),
        InfoCard(
          children: [
            InfoRow(label: 'Montant saisi', value: formatFcfa(amount)),
            InfoRow(label: 'Maximum par paiement', value: formatFcfa(max)),
          ],
        ),
      ],
    );
  }
}

/// Écran 33 : « Plafond mensuel atteint », avec ce qu'il reste à payer ce mois-ci.
class MonthlyCapView extends StatelessWidget {
  const MonthlyCapView({
    required this.paid,
    required this.max,
    required this.remaining,
    this.now,
    super.key,
  });

  factory MonthlyCapView.fromArguments(Object? arguments) {
    final data = _map(arguments);
    return MonthlyCapView(
      paid: _int(data['paid']),
      max: _int(data['max']),
      remaining: _int(data['remaining']),
    );
  }

  final int paid;
  final int max;
  final int remaining;

  /// Horloge injectable pour les tests.
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.close_rounded,
      iconColor: AppColors.debit,
      title: 'Plafond mensuel atteint',
      actions: [_editAmountButton(), const SizedBox(height: 8), _homeButton()],
      children: [
        StatusParagraph(
          'Vous avez atteint la limite de ${formatFcfa(max)} par mois.',
        ),
        Text(
          'Il vous reste ${formatFcfa(remaining)} ce mois-ci.',
          key: const ValueKey('remaining'),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.ink,
          ),
        ),
        InfoCard(
          children: [
            InfoRow(label: 'Payé ce mois-ci', value: formatFcfa(paid)),
            InfoRow(label: 'Plafond mensuel', value: formatFcfa(max)),
            InfoRow(
              label: 'Remise à zéro',
              value: formatNextMonthStart((now ?? DateTime.now)()),
            ),
          ],
        ),
      ],
    );
  }
}

/// Écran 34 : « Marchand introuvable ou non validé ».
class MerchantNotFoundView extends StatelessWidget {
  const MerchantNotFoundView({required this.code, super.key});

  final String code;

  /// Revient à l'accueil puis ouvre l'écran voulu : on ne garde pas les écrans du paiement avorté.
  void _restart(String route) {
    Get.until((r) => r.settings.name == Routes.home);
    push(route);
  }

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.storefront_outlined,
      iconColor: AppColors.debit,
      title: 'Marchand introuvable',
      actions: [
        FilledButton(
          key: const ValueKey('enter_other_id'),
          onPressed: () => _restart(Routes.payEnterId),
          child: const Text('Saisir un autre ID'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('scan_again'),
          onPressed: () => _restart(Routes.payScan),
          child: const Text('Scanner un QR code'),
        ),
      ],
      children: [
        StatusParagraph(
          code.isEmpty
              ? 'Aucun marchand validé ne correspond à cet ID. '
                    'Vérifiez l\'ID avec le marchand.'
              : 'Aucun marchand validé ne correspond à l\'ID $code. '
                    'Vérifiez l\'ID avec le marchand.',
        ),
      ],
    );
  }
}

/// Écran 36 : « Connexion perdue » : on ne sait pas si le paiement est passé, donc on demande
/// de vérifier l'historique avant de réessayer (pour ne pas payer deux fois).
class UncertainPaymentView extends StatelessWidget {
  const UncertainPaymentView({
    required this.amount,
    required this.merchant,
    super.key,
  });

  factory UncertainPaymentView.fromArguments(Object? arguments) {
    final data = _map(arguments);
    return UncertainPaymentView(
      amount: _int(data['amount']),
      merchant: data['merchant'] as String? ?? '',
    );
  }

  final int amount;
  final String merchant;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.wifi_off_rounded,
      iconColor: AppColors.debit,
      title: 'Connexion perdue',
      actions: [
        FilledButton(
          key: const ValueKey('see_history'),
          // Accueil, ouvert directement sur l'onglet Historique.
          onPressed: () => offAll(Routes.home, arguments: 1),
          child: const Text('Voir mon historique'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('retry_later'),
          onPressed: () => offAll(Routes.home),
          child: const Text('Réessayer plus tard'),
        ),
      ],
      children: [
        const StatusParagraph('Nous n\'avons pas pu confirmer votre paiement.'),
        const StatusParagraph(
          'Vérifiez votre historique avant de réessayer, pour ne pas payer deux fois.',
        ),
        InfoCard(
          children: [
            InfoRow(label: 'Montant', value: formatFcfa(amount)),
            InfoRow(label: 'À', value: merchant),
          ],
        ),
      ],
    );
  }
}

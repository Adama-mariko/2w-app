import 'package:equatable/equatable.dart';

import 'merchant_preview.dart';

/// Un paiement en cours de préparation : le marchand choisi, puis le montant.
class PaymentDraft extends Equatable {
  const PaymentDraft({required this.merchant, this.amount = 0, this.balance});

  final MerchantPreview merchant;
  final int amount;

  /// Solde connu au moment de la saisie (affichage seulement : le serveur reste seul juge).
  final int? balance;

  PaymentDraft withAmount(int value) =>
      PaymentDraft(merchant: merchant, amount: value, balance: balance);

  @override
  List<Object?> get props => [merchant, amount, balance];
}

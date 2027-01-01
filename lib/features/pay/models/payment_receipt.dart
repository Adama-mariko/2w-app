import 'package:equatable/equatable.dart';

/// Le reçu d'un paiement réussi, tel que l'API le renvoie.
class PaymentReceipt extends Equatable {
  const PaymentReceipt({
    required this.transactionId,
    required this.reference,
    required this.amount,
    required this.payerName,
    required this.merchantName,
    required this.merchantCode,
    required this.newBalance,
    required this.createdAt,
  });

  final String transactionId;
  final String reference;
  final int amount;
  final String payerName;
  final String merchantName;
  final String merchantCode;

  /// Solde après le paiement, calculé par le serveur.
  final int newBalance;
  final DateTime createdAt;

  factory PaymentReceipt.fromMap(Map<String, dynamic> data) => PaymentReceipt(
    transactionId: data['transactionId'] as String? ?? '',
    reference: data['reference'] as String? ?? '',
    amount: (data['amount'] as num?)?.toInt() ?? 0,
    payerName: data['payerName'] as String? ?? '',
    merchantName: data['merchantName'] as String? ?? '',
    merchantCode: data['merchantCode'] as String? ?? '',
    newBalance: (data['newBalance'] as num?)?.toInt() ?? 0,
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (data['createdAt'] as num?)?.toInt() ?? 0,
      isUtc: true,
    ),
  );

  @override
  List<Object?> get props => [
    transactionId,
    reference,
    amount,
    payerName,
    merchantName,
    merchantCode,
    newBalance,
    createdAt,
  ];
}

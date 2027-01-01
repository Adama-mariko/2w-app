import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Sens d'une opération pour l'utilisateur connecté.
enum TransactionDirection { credit, debit }

enum TransactionKind { qrPayment, topUp }

/// Une ligne de l'historique, déjà vue du côté de l'utilisateur (reçu ou payé).
class TransactionItem extends Equatable {
  const TransactionItem({
    required this.id,
    required this.kind,
    required this.direction,
    required this.amount,
    required this.title,
    required this.createdAt,
    this.reference = '',
    this.fee = 0,
    this.otherPhone = '',
    this.merchantCode = '',
    this.balanceAfter,
  });

  final String id;
  final TransactionKind kind;
  final TransactionDirection direction;

  /// Montant en FCFA, toujours positif : le sens est dans [direction].
  final int amount;

  /// L'autre partie : le marchand payé, le client qui a payé, ou World-Wallet pour une recharge.
  final String title;
  final String reference;
  final DateTime createdAt;

  /// Frais en FCFA (0 en V1).
  final int fee;

  /// Le numéro du client, visible seulement par le marchand qui a reçu le paiement.
  final String otherPhone;

  /// L'ID du marchand payé (ou du marchand lui-même).
  final String merchantCode;

  /// Le solde de l'utilisateur juste après cette opération, s'il est connu.
  final int? balanceAfter;

  bool get isCredit => direction == TransactionDirection.credit;

  /// « Paiement reçu », « Paiement QR » ou « Recharge ».
  String get label => switch (kind) {
    TransactionKind.topUp => 'Recharge',
    TransactionKind.qrPayment => isCredit ? 'Paiement reçu' : 'Paiement QR',
  };

  /// `null` quand l'opération ne concerne pas [uid] (document inattendu) : on l'ignore.
  static TransactionItem? fromFirestore(
    String id,
    Map<String, dynamic> data, {
    required String uid,
  }) {
    final type = data['type'];
    final amount = (data['amount'] as num?)?.toInt();
    final created = data['createdAt'];
    if (amount == null || created is! Timestamp) return null;

    if (type == 'topup' && data['recipientUid'] == uid) {
      return TransactionItem(
        id: id,
        kind: TransactionKind.topUp,
        direction: TransactionDirection.credit,
        amount: amount,
        title: 'World-Wallet',
        reference: data['reference'] as String? ?? '',
        createdAt: created.toDate().toUtc(),
        fee: (data['fee'] as num?)?.toInt() ?? 0,
        balanceAfter: (data['recipientBalanceAfter'] as num?)?.toInt(),
      );
    }

    if (type != 'qr_payment') return null;

    final paid = data['payerUid'] == uid;
    final received = data['merchantUid'] == uid;
    if (!paid && !received) return null;

    final other = paid
        ? (data['merchantName'] as String? ?? data['merchantCode'] as String?)
        : (data['payerName'] as String?);
    return TransactionItem(
      id: id,
      kind: TransactionKind.qrPayment,
      direction: paid
          ? TransactionDirection.debit
          : TransactionDirection.credit,
      amount: amount,
      title: other ?? '',
      reference: data['reference'] as String? ?? '',
      createdAt: created.toDate().toUtc(),
      fee: (data['fee'] as num?)?.toInt() ?? 0,
      // Le numéro du client n'est montré qu'au marchand qui reçoit.
      otherPhone: paid ? '' : data['payerPhone'] as String? ?? '',
      merchantCode: data['merchantCode'] as String? ?? '',
      balanceAfter:
          ((paid ? data['payerBalanceAfter'] : data['merchantBalanceAfter'])
                  as num?)
              ?.toInt(),
    );
  }

  factory TransactionItem.fromJson(Map<String, dynamic> json) =>
      TransactionItem(
        id: json['id'] as String? ?? '',
        kind: TransactionKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => TransactionKind.qrPayment,
        ),
        direction: TransactionDirection.values.firstWhere(
          (d) => d.name == json['direction'],
          orElse: () => TransactionDirection.debit,
        ),
        amount: (json['amount'] as num?)?.toInt() ?? 0,
        title: json['title'] as String? ?? '',
        reference: json['reference'] as String? ?? '',
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
        fee: (json['fee'] as num?)?.toInt() ?? 0,
        otherPhone: json['otherPhone'] as String? ?? '',
        merchantCode: json['merchantCode'] as String? ?? '',
        balanceAfter: (json['balanceAfter'] as num?)?.toInt(),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'direction': direction.name,
    'amount': amount,
    'title': title,
    'reference': reference,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'fee': fee,
    'otherPhone': otherPhone,
    'merchantCode': merchantCode,
    'balanceAfter': balanceAfter,
  };

  @override
  List<Object?> get props => [
    id,
    kind,
    direction,
    amount,
    title,
    reference,
    createdAt,
    fee,
    otherPhone,
    merchantCode,
    balanceAfter,
  ];
}

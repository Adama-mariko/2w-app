import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Une dépense notée dans « Mes dépenses ». Elle ne modifie jamais le solde 2W.
class Expense extends Equatable {
  const Expense({
    required this.id,
    required this.label,
    required this.amount,
    required this.spentAt,
  });

  final String id;
  final String label;
  final int amount;
  final DateTime spentAt;

  /// `null` quand le document est incomplet : on l'ignore.
  static Expense? fromFirestore(String id, Map<String, dynamic> data) {
    final amount = (data['amount'] as num?)?.toInt();
    final spent = data['spentAt'];
    final label = data['label'];
    if (amount == null || spent is! Timestamp || label is! String) return null;
    return Expense(
      id: id,
      label: label,
      amount: amount,
      spentAt: spent.toDate().toUtc(),
    );
  }

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String? ?? '',
    label: json['label'] as String? ?? '',
    amount: (json['amount'] as num?)?.toInt() ?? 0,
    spentAt:
        DateTime.tryParse(json['spentAt'] as String? ?? '')?.toUtc() ??
        DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'amount': amount,
    'spentAt': spentAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [id, label, amount, spentAt];
}

import '../../../core/utils/amount_format.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/phone_utils.dart';
import '../../home/models/transaction_item.dart';

/// Une ligne « libellé / valeur » du détail d'une transaction.
class DetailLine {
  const DetailLine(this.label, this.value, {this.highlight = false});

  final String label;
  final String value;

  /// Ligne mise en avant (fond orange doux) : le numéro de celui qui a payé.
  final bool highlight;
}

/// Ce que montrent l'écran « Détail » (16) et le reçu PDF : une seule source, pour que les
/// deux disent la même chose.
extension TransactionDetail on TransactionItem {
  /// « Paiement reçu par QR code », « Paiement par QR code » ou « Recharge World-Wallet ».
  String get headline => switch (kind) {
    TransactionKind.topUp => 'Recharge World-Wallet',
    TransactionKind.qrPayment =>
      isCredit ? 'Paiement reçu par QR code' : 'Paiement par QR code',
  };

  String get typeLabel => switch (kind) {
    TransactionKind.topUp => 'Recharge',
    TransactionKind.qrPayment => 'Paiement QR code',
  };

  List<DetailLine> get detailLines => [
    DetailLine('Date et heure', formatReceiptDate(createdAt)),
    DetailLine('Type', typeLabel),
    if (reference.isNotEmpty) DetailLine('Référence', reference),
    DetailLine('Frais', formatFcfa(fee)),
    if (kind == TransactionKind.qrPayment && isCredit) ...[
      // Maquette : « Payé par » montre le numéro ; le nom vient en plus.
      if (otherPhone.isNotEmpty) ...[
        DetailLine(
          'Payé par',
          formatInternationalPhone(otherPhone),
          highlight: true,
        ),
        if (title.isNotEmpty) DetailLine('Client', title),
      ] else if (title.isNotEmpty)
        DetailLine('Payé par', title),
    ],
    if (kind == TransactionKind.qrPayment && !isCredit) ...[
      if (title.isNotEmpty) DetailLine('Payé à', title),
      if (merchantCode.isNotEmpty) DetailLine('ID marchand', merchantCode),
    ],
    if (balanceAfter != null)
      DetailLine('Solde après', formatFcfa(balanceAfter!)),
  ];
}

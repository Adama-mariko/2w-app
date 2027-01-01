import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../../core/utils/date_format.dart';
import '../../merchant/widgets/merchant_status_scaffold.dart';
import '../models/payment_receipt.dart';
import '../receipt_pdf.dart';

/// Écran 14 : « Paiement réussi », avec le reçu complet.
class PaymentSuccessView extends StatefulWidget {
  const PaymentSuccessView({
    required this.receipt,
    this.shareReceipt = _share,
    super.key,
  });

  final PaymentReceipt receipt;

  /// Partage le reçu (remplaçable dans les tests).
  final Future<void> Function(PaymentReceipt receipt) shareReceipt;

  static Future<void> _share(PaymentReceipt receipt) async {
    await Printing.sharePdf(
      bytes: await buildReceiptPdf(receipt),
      filename: 'recu-2w-${receipt.reference}.pdf',
    );
  }

  @override
  State<PaymentSuccessView> createState() => _PaymentSuccessViewState();
}

class _PaymentSuccessViewState extends State<PaymentSuccessView> {
  bool _sharing = false;
  String? _error;

  Future<void> _download() async {
    if (_sharing) return;
    setState(() {
      _sharing = true;
      _error = null;
    });
    try {
      await widget.shareReceipt(widget.receipt);
    } catch (_) {
      if (mounted) setState(() => _error = 'Le reçu n\'a pas pu être créé.');
    }
    if (mounted) setState(() => _sharing = false);
  }

  @override
  Widget build(BuildContext context) {
    final receipt = widget.receipt;
    return PopScope(
      // Le paiement est fait : « retour » ramène à l'accueil, jamais à la confirmation.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) offAll(Routes.home);
      },
      child: MerchantStatusScaffold(
        icon: Icons.check_rounded,
        title: 'Paiement réussi',
        actions: [
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _error!,
                key: const ValueKey('receipt_error'),
                style: const TextStyle(color: AppColors.debit),
              ),
            ),
          FilledButton(
            key: const ValueKey('done'),
            onPressed: () => offAll(Routes.home),
            style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
            child: const Text('Terminé'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            key: const ValueKey('download_receipt'),
            onPressed: _sharing ? null : _download,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text('Télécharger le reçu'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
            ),
          ),
        ],
        children: [
          Text(
            formatFcfa(receipt.amount),
            key: const ValueKey('receipt_amount'),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
          InfoCard(
            children: [
              InfoRow(label: 'Payé par', value: receipt.payerName),
              InfoRow(label: 'Payé à', value: receipt.merchantName),
              InfoRow(label: 'ID marchand', value: receipt.merchantCode),
              InfoRow(
                label: 'Date',
                value: formatReceiptDate(receipt.createdAt),
              ),
              InfoRow(label: 'Réf.', value: receipt.reference),
              InfoRow(
                label: 'Nouveau solde',
                value: formatFcfa(receipt.newBalance),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

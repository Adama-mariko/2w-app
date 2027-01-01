import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../../core/utils/external_links.dart';
import '../../home/models/transaction_item.dart';
import '../models/transaction_detail.dart';
import '../services/transaction_receipt_pdf.dart';
import '../widgets/dotted_divider.dart';

/// Écran 16 : le détail complet d'une opération, avec reçu PDF et « Signaler un problème ».
class TransactionDetailView extends StatefulWidget {
  const TransactionDetailView({
    required this.item,
    this.shareReceipt = _share,
    this.reportProblem = _report,
    super.key,
  });

  final TransactionItem item;

  /// Partage le reçu (remplaçable dans les tests).
  final Future<void> Function(TransactionItem item) shareReceipt;

  /// Ouvre WhatsApp avec un message déjà écrit (remplaçable dans les tests).
  final Future<bool> Function(String message) reportProblem;

  static Future<void> _share(TransactionItem item) async {
    await Printing.sharePdf(
      bytes: await buildTransactionReceiptPdf(item),
      filename:
          'recu-2w-${item.reference.isEmpty ? item.id : item.reference}.pdf',
    );
  }

  static Future<bool> _report(String message) => openWhatsApp(message);

  @override
  State<TransactionDetailView> createState() => _TransactionDetailViewState();
}

class _TransactionDetailViewState extends State<TransactionDetailView> {
  bool _busy = false;
  String? _error;

  Future<void> _download() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.shareReceipt(widget.item);
    } catch (_) {
      if (mounted) setState(() => _error = 'Le reçu n\'a pas pu être créé.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _report() async {
    final item = widget.item;
    final ref = item.reference.isEmpty ? item.id : item.reference;
    final opened = await widget.reportProblem(
      'Bonjour, je signale un problème sur la transaction $ref '
      '(${formatFcfa(item.amount)}).',
    );
    if (!opened && mounted) {
      setState(() => _error = 'WhatsApp n\'a pas pu s\'ouvrir.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final color = item.isCredit ? AppColors.credit : AppColors.debit;
    final sign = item.isCredit ? '+' : '−';

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Détail'),
        actions: [
          IconButton(
            key: const ValueKey('download_icon'),
            tooltip: 'Télécharger le reçu',
            onPressed: _busy ? null : _download,
            icon: const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.12),
                ),
                child: Icon(
                  item.isCredit
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  color: color,
                  size: 32,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$sign\u00A0${formatFcfa(item.amount)}',
                key: const ValueKey('detail_amount'),
                style: TextStyle(
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.credit.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_rounded,
                      color: AppColors.credit,
                      size: 16,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Réussie',
                      style: TextStyle(
                        color: AppColors.credit,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              item.headline,
              textAlign: TextAlign.center,
              key: const ValueKey('detail_headline'),
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 20),
            _DetailCard(lines: item.detailLines),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                key: const ValueKey('detail_error'),
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.debit),
              ),
            ],
            const SizedBox(height: 20),
            OutlinedButton.icon(
              key: const ValueKey('download_receipt'),
              onPressed: _busy ? null : _download,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.ink,
                minimumSize: const Size.fromHeight(52),
                side: const BorderSide(color: AppColors.ink, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              icon: const Icon(Icons.download_rounded),
              label: const Text('Télécharger le reçu'),
            ),
            const SizedBox(height: 4),
            TextButton(
              key: const ValueKey('report_problem'),
              onPressed: _report,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.debit,
                minimumSize: const Size.fromHeight(48),
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: const Text('Signaler un problème'),
            ),
          ],
        ),
      ),
    );
  }
}

/// La carte grise du détail : lignes séparées par des pointillés, la ligne du numéro en orange doux.
class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.lines});

  final List<DetailLine> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F6F6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          for (var i = 0; i < lines.length; i++) ...[
            if (i > 0)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: DottedDivider(),
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: lines[i].highlight ? AppColors.primarySoft : null,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    child: Text(
                      lines[i].label,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      lines[i].value,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

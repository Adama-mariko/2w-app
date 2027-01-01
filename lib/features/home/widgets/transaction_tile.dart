import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../../core/utils/date_format.dart';
import '../models/transaction_item.dart';

/// Une ligne de « Transactions » : sens, autre partie, type · date, montant signé.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    required this.item,
    required this.now,
    required this.onTap,
    this.timeOnly = false,
    super.key,
  });

  final TransactionItem item;
  final DateTime now;
  final VoidCallback onTap;

  /// Dans l'historique, le jour est déjà dans le titre du groupe : on ne montre que l'heure.
  final bool timeOnly;

  @override
  Widget build(BuildContext context) {
    final color = item.isCredit ? AppColors.credit : AppColors.debit;
    final sign = item.isCredit ? '+' : '−';
    final when = timeOnly
        ? formatTime(item.createdAt)
        : formatRelativeDay(item.createdAt, now: now);

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.12),
              ),
              child: Icon(
                item.isCredit
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: color,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title.isEmpty ? '—' : item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  // Les crédits ont leur libellé en vert gras, comme sur la maquette.
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: item.label,
                          style: TextStyle(
                            color: item.isCredit
                                ? AppColors.credit
                                : AppColors.textMuted,
                            fontWeight: item.isCredit
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                        TextSpan(text: ' · $when'),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$sign\u00A0${formatFcfaShort(item.amount)}',
                  style: TextStyle(fontWeight: FontWeight.w800, color: color),
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

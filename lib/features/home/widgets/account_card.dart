import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../view_model/home_view_model.dart';

/// Carte « Compte 2W » : solde (masquable) et, selon l'état, « Client » ou l'ID marchand + QR.
class AccountCard extends StatelessWidget {
  const AccountCard({
    required this.state,
    required this.balance,
    required this.balanceHidden,
    required this.onToggleBalance,
    this.userCode = '',
    this.merchantCode,
    this.onQr,
    super.key,
  });

  final HomeAccountState state;
  final int balance;
  final bool balanceHidden;
  final VoidCallback onToggleBalance;
  final String userCode;
  final String? merchantCode;
  final VoidCallback? onQr;

  @override
  Widget build(BuildContext context) {
    final validated = state == HomeAccountState.merchantValidated;
    final subtitle = validated
        ? (merchantCode ?? '')
        : (userCode.isEmpty ? 'Client' : 'Client · $userCode');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text(
                      'Compte 2W',
                      style: TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                    IconButton(
                      key: const ValueKey('balance_toggle'),
                      tooltip: balanceHidden
                          ? 'Afficher le solde'
                          : 'Masquer le solde',
                      onPressed: onToggleBalance,
                      icon: Icon(
                        balanceHidden
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ],
                ),
                Text(
                  balanceHidden ? '••••••' : formatFcfa(balance),
                  key: const ValueKey('balance_text'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  key: const ValueKey('account_subtitle'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          if (validated)
            Semantics(
              button: true,
              label: 'Mon QR code',
              child: InkWell(
                key: const ValueKey('card_qr'),
                onTap: onQr,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.qr_code_2_rounded,
                    color: AppColors.ink,
                    size: 36,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

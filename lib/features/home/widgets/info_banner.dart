import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Bandeau d'information (orange doux) : « Votre solde est de 0 FCFA… ».
class InfoBanner extends StatelessWidget {
  const InfoBanner({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primarySoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.primaryDark,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.primaryDark, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bandeau jaune « Validation en cours » (demande marchand pas encore validée).
class PendingBanner extends StatelessWidget {
  const PendingBanner({required this.shopName, super.key});

  final String shopName;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('pending_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.pendingBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.pendingBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.hourglass_top_rounded, color: AppColors.pendingText),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Validation en cours',
                  style: TextStyle(
                    color: AppColors.pendingText,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Votre demande marchand « $shopName » est en cours de '
                  'validation. Votre ID et votre QR code apparaîtront ici.',
                  style: const TextStyle(
                    color: AppColors.pendingText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

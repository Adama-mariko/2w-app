import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../merchant/widgets/merchant_status_scaffold.dart';
import '../widgets/auth_message.dart';

/// Écran 29 : « PIN incorrect » avec le nombre d'essais restants.
class PinIncorrectView extends StatelessWidget {
  const PinIncorrectView({required this.attemptsLeft, super.key});

  final int attemptsLeft;

  @override
  Widget build(BuildContext context) {
    final left = attemptsLeft.clamp(0, 99);
    return AuthStatusScaffold(
      icon: Icons.close_rounded,
      title: 'PIN incorrect',
      actions: [
        FilledButton(
          key: const ValueKey('retry'),
          onPressed: Get.back<void>,
          child: const Text('Réessayer'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => replace(Routes.forgotPin),
          child: const Text(
            'PIN oublié ?',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
      children: [
        const StatusText('Le code saisi n\'est pas le bon.'),
        StatusText(
          left <= 1
              ? 'Il vous reste $left essai.'
              : 'Il vous reste $left essais.',
          bold: true,
        ),
        const InfoCard(
          children: [
            InfoRow(label: 'Après 3 erreurs', value: 'Compte bloqué 15 min'),
          ],
        ),
      ],
    );
  }
}

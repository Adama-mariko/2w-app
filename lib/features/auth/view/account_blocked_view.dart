import 'package:flutter/material.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/external_links.dart';
import '../widgets/auth_message.dart';

/// Écran 35 : « Compte bloqué » par l'administrateur.
class AccountBlockedView extends StatelessWidget {
  const AccountBlockedView({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthStatusScaffold(
      icon: Icons.block,
      title: 'Compte bloqué',
      actions: [
        FilledButton.icon(
          key: const ValueKey('contact'),
          onPressed: () => openWhatsApp(
            'Bonjour, mon compte 2W est bloqué. Pouvez-vous m\'aider ?',
          ),
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Contacter World-Wallet'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => offAll(Routes.login),
          child: const Text(
            'Retour à la connexion',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
      children: const [
        StatusText('Votre compte a été bloqué par l\'administrateur.'),
        StatusText('Vous ne pouvez plus vous connecter ni payer.'),
      ],
    );
  }
}

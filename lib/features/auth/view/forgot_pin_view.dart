import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/external_links.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/widgets/centered_scroll.dart';
import '../widgets/phone_field.dart';

/// Écran 5 : « PIN oublié » — la réinitialisation passe par World-Wallet (WhatsApp).
class ForgotPinView extends StatefulWidget {
  const ForgotPinView({super.key});

  @override
  State<ForgotPinView> createState() => _ForgotPinViewState();
}

class _ForgotPinViewState extends State<ForgotPinView> {
  String _phone = '';
  bool _failed = false;

  Future<void> _openWhatsApp() async {
    final number = isValidLocalPhone(_phone)
        ? ' ${formatInternationalPhone(toInternationalPhone(_phone))}'
        : '';
    final opened = await openWhatsApp(
      'Bonjour, j\'ai oublié mon PIN 2W. Mon numéro de compte :$number',
    );
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('PIN oublié')),
      body: SafeArea(
        child: CenteredScroll(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Contactez World-Wallet',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Votre PIN sera réinitialisé par l\'équipe après vérification de votre identité.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Numéro du compte',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 8),
              PhoneField(
                key: const ValueKey('forgot_phone'),
                onChanged: (value) => setState(() => _phone = value),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primaryBorder),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.schedule, color: AppColors.primaryDark),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Délai habituel : le jour même',
                        style: TextStyle(color: AppColors.primaryDark),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                key: const ValueKey('forgot_whatsapp'),
                onPressed: _openWhatsApp,
                icon: const Icon(Icons.chat_outlined),
                label: const Text('Écrire sur WhatsApp'),
              ),
              if (_failed) ...[
                const SizedBox(height: 12),
                const Text(
                  'Impossible d\'ouvrir WhatsApp. Contactez World-Wallet directement.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.debit),
                ),
              ],
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: Get.back<void>,
                  child: const Text(
                    'Retour à la connexion',
                    style: TextStyle(color: AppColors.primaryDark),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/external_links.dart';
import '../../../core/widgets/dashed_box.dart';
import '../../home/models/merchant_info.dart';
import '../widgets/merchant_status_scaffold.dart';

/// Écrans 21, 22 et 23 : l'état de la demande marchand (envoyée, activée, refusée).
class MerchantStatusView extends StatelessWidget {
  const MerchantStatusView({required this.info, super.key});

  final MerchantInfo info;

  @override
  Widget build(BuildContext context) {
    return switch (info.status) {
      MerchantStatus.pending => _Pending(info: info),
      MerchantStatus.validated => _Validated(info: info),
      MerchantStatus.rejected => _Rejected(info: info),
      MerchantStatus.suspended => _Suspended(info: info),
    };
  }
}

void _backHome() => offAll(Routes.home);

Widget _homeButton() => TextButton(
  key: const ValueKey('back_home'),
  onPressed: _backHome,
  child: const Text(
    'Retour à l\'accueil',
    style: TextStyle(
      color: AppColors.textSecondary,
      fontWeight: FontWeight.w700,
    ),
  ),
);

Widget _contactButton(String message) => FilledButton.icon(
  key: const ValueKey('contact'),
  onPressed: () => openWhatsApp(message),
  icon: const Icon(Icons.chat_outlined),
  label: const Text('Contacter World-Wallet'),
);

/// Écran 21.
class _Pending extends StatelessWidget {
  const _Pending({required this.info});

  final MerchantInfo info;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.hourglass_top_rounded,
      outlined: true,
      title: 'Demande envoyée',
      actions: [
        FilledButton(
          key: const ValueKey('back_home'),
          onPressed: _backHome,
          style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
          child: const Text('Retour à l\'accueil'),
        ),
      ],
      children: [
        const StatusParagraph('Votre demande est en cours de validation.'),
        const StatusParagraph('Vous serez notifié dès qu\'elle sera traitée.'),
        InfoCard(
          children: [
            InfoRow(label: 'Boutique', value: info.shopName),
            const InfoRow(label: 'Statut', value: 'En attente'),
            const InfoRow(
              label: 'ID marchand',
              value: 'Attribué à la validation',
            ),
          ],
        ),
      ],
    );
  }
}

/// Écran 22.
class _Validated extends StatelessWidget {
  const _Validated({required this.info});

  final MerchantInfo info;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      icon: Icons.storefront_rounded,
      title: 'Vous êtes marchand !',
      actions: [
        FilledButton(
          key: const ValueKey('see_qr'),
          onPressed: () => push(Routes.merchantQr),
          child: const Text('Voir mon QR code'),
        ),
        const SizedBox(height: 8),
        _homeButton(),
      ],
      children: [
        Text(
          info.shopName,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        DashedBox(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              const Text(
                'Votre ID marchand',
                style: TextStyle(color: AppColors.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                info.merchantCode ?? '',
                key: const ValueKey('merchant_code'),
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: AppColors.primary,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const StatusParagraph(
          'Affichez votre QR code pour recevoir vos premiers paiements.',
        ),
      ],
    );
  }
}

/// Écran 23.
class _Rejected extends StatelessWidget {
  const _Rejected({required this.info});

  final MerchantInfo info;

  @override
  Widget build(BuildContext context) {
    final reason = info.rejectionReason;
    return MerchantStatusScaffold(
      appBarTitle: 'Compte marchand',
      icon: Icons.close_rounded,
      iconColor: AppColors.debit,
      title: 'Demande refusée',
      actions: [
        FilledButton.icon(
          key: const ValueKey('contact'),
          onPressed: () => openWhatsApp(
            'Bonjour, ma demande marchand « ${info.shopName} » a été refusée. '
            'Pouvez-vous m\'aider ?',
          ),
          icon: const Icon(Icons.chat_outlined),
          label: const Text('Contacter World-Wallet'),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('retry'),
          onPressed: () => replace(Routes.becomeMerchant),
          child: const Text('Refaire une demande'),
        ),
        const SizedBox(height: 8),
        _homeButton(),
      ],
      children: [
        StatusParagraph(
          'Votre demande pour « ${info.shopName} » n\'a pas été acceptée.',
        ),
        if (reason != null && reason.isNotEmpty)
          Container(
            key: const ValueKey('rejection_reason'),
            width: double.infinity,
            margin: const EdgeInsets.only(top: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFDECEA),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'MOTIF DONNÉ PAR L\'ÉQUIPE',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.debit,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  reason,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: AppColors.ink,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Compte marchand suspendu par l'équipe : pas d'écran dédié dans la maquette, on reste sobre.
class _Suspended extends StatelessWidget {
  const _Suspended({required this.info});

  final MerchantInfo info;

  @override
  Widget build(BuildContext context) {
    return MerchantStatusScaffold(
      appBarTitle: 'Compte marchand',
      icon: Icons.pause_circle_outline,
      iconColor: AppColors.debit,
      title: 'Compte marchand suspendu',
      actions: [
        _contactButton(
          'Bonjour, mon compte marchand « ${info.shopName} » est suspendu. '
          'Pouvez-vous m\'aider ?',
        ),
        const SizedBox(height: 8),
        _homeButton(),
      ],
      children: [
        StatusParagraph(
          'Votre compte marchand « ${info.shopName} » est suspendu. '
          'Contactez World-Wallet pour en savoir plus.',
        ),
      ],
    );
  }
}

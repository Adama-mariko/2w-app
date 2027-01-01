import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/external_links.dart';
import '../../home/repositories/home_repository.dart';
import '../services/qr_poster.dart';
import '../services/qr_sharer.dart';
import '../view_model/merchant_qr_view_model.dart';

const Color _night = Color(0xFF0A0A0A);

/// Écran 24 : « Mon QR code » en plein écran, avec le logo 2W au centre.
/// Sert d'écran seul (bouton retour) et d'onglet « Mon QR » de la barre du bas.
class MerchantQrView extends StatefulWidget {
  const MerchantQrView({
    this.showBack = true,
    this.active = true,
    this.viewModel,
    super.key,
  });

  /// Faux dans l'onglet de la barre du bas : pas de flèche de retour.
  final bool showBack;

  /// Faux quand l'onglet n'est pas affiché ; il relit le compte en redevenant actif
  /// (la demande a pu être validée entre-temps).
  final bool active;

  final MerchantQrViewModel? viewModel;

  @override
  State<MerchantQrView> createState() => _MerchantQrViewState();
}

class _MerchantQrViewState extends State<MerchantQrView>
    with WidgetsBindingObserver {
  late final MerchantQrViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        MerchantQrViewModel(
          home: sl<HomeRepository>(),
          sharer: SystemQrSharer(),
        );
    WidgetsBinding.instance.addObserver(this);
    _viewModel.load();
  }

  @override
  void didUpdateWidget(covariant MerchantQrView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _viewModel.load();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.active) _viewModel.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<MerchantQrViewModel>(
        builder: (context, vm, _) => Scaffold(
          backgroundColor: _night,
          appBar: AppBar(
            title: const Text('Mon QR code'),
            automaticallyImplyLeading: widget.showBack,
            backgroundColor: _night,
            foregroundColor: Colors.white,
            titleTextStyle: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
            systemOverlayStyle: SystemUiOverlayStyle.light,
          ),
          body: SafeArea(
            child: switch (vm.state) {
              MerchantQrState.loading => const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              MerchantQrState.validated => _QrContent(viewModel: vm),
              MerchantQrState.notMerchant => _Message(
                icon: Icons.storefront_outlined,
                title: 'Pas encore marchand',
                text:
                    'Devenez marchand pour recevoir des paiements avec votre '
                    'QR code 2W.',
                buttonKey: 'become_merchant',
                buttonLabel: 'Devenir marchand',
                onPressed: () => push(Routes.becomeMerchant),
              ),
              MerchantQrState.pending => _PendingContent(
                shopName: vm.merchant?.shopName ?? '',
                onSeeRequest: () =>
                    push(Routes.merchantStatus, arguments: vm.merchant),
              ),
              MerchantQrState.rejected => _Message(
                icon: Icons.close_rounded,
                title: 'Demande refusée',
                text:
                    'Votre demande marchand n\'a pas été acceptée : pas de '
                    'QR code pour le moment.',
                buttonKey: 'see_request',
                buttonLabel: 'Voir ma demande',
                onPressed: () =>
                    push(Routes.merchantStatus, arguments: vm.merchant),
              ),
              MerchantQrState.suspended => _Message(
                icon: Icons.pause_circle_outline,
                title: 'Compte marchand suspendu',
                text:
                    'Votre QR code est désactivé. Contactez World-Wallet pour '
                    'en savoir plus.',
                buttonKey: 'contact',
                buttonLabel: 'Contacter World-Wallet',
                onPressed: () => openWhatsApp(
                  'Bonjour, mon compte marchand est suspendu. '
                  'Pouvez-vous m\'aider ?',
                ),
              ),
            },
          ),
        ),
      ),
    );
  }
}

class _QrContent extends StatelessWidget {
  const _QrContent({required this.viewModel});

  final MerchantQrViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = (constraints.maxWidth - 112).clamp(160.0, 300.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              _TicketCard(
                shopName: viewModel.shopName,
                shopKey: const ValueKey('qr_shop_name'),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      color: Colors.white,
                      child: QrImageView(
                        key: const ValueKey('qr_image'),
                        data: viewModel.code,
                        size: side,
                        padding: EdgeInsets.zero,
                        errorCorrectionLevel: QrErrorCorrectLevel.H,
                        backgroundColor: Colors.white,
                        eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Colors.black,
                        ),
                        dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Colors.black,
                        ),
                        embeddedImage: const AssetImage(qrLogoAsset),
                        embeddedImageStyle: QrEmbeddedImageStyle(
                          size: Size(side * 0.2, side * 0.2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      viewModel.code,
                      key: const ValueKey('qr_code_text'),
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: AppColors.primary,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Scannez pour payer avec 2W',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              if (viewModel.error != null) ...[
                Text(
                  viewModel.error!,
                  key: const ValueKey('qr_error'),
                  style: const TextStyle(color: Color(0xFFFF8A80)),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                key: const ValueKey('qr_share'),
                onPressed: viewModel.isBusy ? null : viewModel.share,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  disabledBackgroundColor: const Color(0xFF1B5E37),
                ),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Partager sur WhatsApp'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const ValueKey('qr_print'),
                onPressed: viewModel.isBusy ? null : viewModel.printOrSave,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                icon: const Icon(Icons.download_rounded),
                label: const Text('Télécharger / imprimer'),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Carte blanche à liseré orange en haut, avec le nom de la boutique.
class _TicketCard extends StatelessWidget {
  const _TicketCard({
    required this.shopName,
    required this.child,
    this.shopKey,
  });

  final String shopName;
  final Widget child;
  final Key? shopKey;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            Text(
              shopName,
              key: shopKey,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }
}

/// Écran 25 : le QR code n'existe pas encore, la demande est en cours de validation.
class _PendingContent extends StatelessWidget {
  const _PendingContent({required this.shopName, required this.onSeeRequest});

  final String shopName;
  final VoidCallback onSeeRequest;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          _TicketCard(
            shopName: shopName,
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 32,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F1F1),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 44,
                        color: Color(0xFFE0A100),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Votre QR code sera disponible après validation de '
                        'votre compte.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.4,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'En attente de validation',
                  key: ValueKey('qr_message_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFD98200),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Vous serez notifié dès que c\'est fait',
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const Opacity(
            opacity: 0.35,
            child: OutlinedButton(
              onPressed: null,
              child: Text('Partager sur WhatsApp'),
            ),
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const ValueKey('see_request'),
            onPressed: onSeeRequest,
            child: const Text(
              'Voir ma demande',
              style: TextStyle(color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.buttonKey,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String text;
  final String buttonKey;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: const Color(0xFF888888)),
            const SizedBox(height: 16),
            Text(
              title,
              key: const ValueKey('qr_message_title'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                color: Color(0xFFBBBBBB),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              key: ValueKey(buttonKey),
              onPressed: onPressed,
              child: Text(buttonLabel),
            ),
          ],
        ),
      ),
    );
  }
}

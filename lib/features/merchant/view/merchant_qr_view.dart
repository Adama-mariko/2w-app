import 'package:flutter/material.dart';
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
          appBar: AppBar(
            title: const Text('Mon QR code'),
            automaticallyImplyLeading: widget.showBack,
          ),
          body: SafeArea(
            child: switch (vm.state) {
              MerchantQrState.loading => const Center(
                child: CircularProgressIndicator(),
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
              MerchantQrState.pending => _Message(
                icon: Icons.hourglass_top_rounded,
                title: 'Validation en cours',
                text:
                    'Votre QR code apparaîtra ici dès que votre demande '
                    'marchand sera validée.',
                buttonKey: 'see_request',
                buttonLabel: 'Voir ma demande',
                onPressed: () =>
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
        final side = (constraints.maxWidth - 80).clamp(180.0, 320.0);
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            children: [
              Text(
                viewModel.shopName,
                key: const ValueKey('qr_shop_name'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                viewModel.code,
                key: const ValueKey('qr_code_text'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border, width: 2),
                ),
                child: QrImageView(
                  key: const ValueKey('qr_image'),
                  data: viewModel.code,
                  size: side,
                  errorCorrectionLevel: QrErrorCorrectLevel.H,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: AppColors.ink,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.ink,
                  ),
                  embeddedImage: const AssetImage(qrLogoAsset),
                  embeddedImageStyle: QrEmbeddedImageStyle(
                    size: Size(side * 0.2, side * 0.2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Scannez pour payer avec 2W',
                style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 24),
              if (viewModel.error != null) ...[
                Text(
                  viewModel.error!,
                  key: const ValueKey('qr_error'),
                  style: const TextStyle(color: AppColors.debit),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                key: const ValueKey('qr_share'),
                onPressed: viewModel.isBusy ? null : viewModel.share,
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Partager sur WhatsApp'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const ValueKey('qr_print'),
                onPressed: viewModel.isBusy ? null : viewModel.printOrSave,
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
            Icon(icon, size: 56, color: AppColors.textMuted),
            const SizedBox(height: 16),
            Text(
              title,
              key: const ValueKey('qr_message_title'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                color: AppColors.textSecondary,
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

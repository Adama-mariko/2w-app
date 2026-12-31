import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/services/photo_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../home/models/merchant_info.dart';
import '../repositories/merchant_repository.dart';
import '../view_model/become_merchant_view_model.dart';
import '../widgets/piece_tile.dart';

/// Écran 20 : « Devenir marchand » (nom, lieu, CNI recto, CNI verso, photo).
class BecomeMerchantView extends StatefulWidget {
  const BecomeMerchantView({this.viewModel, super.key});

  /// Pour les tests ; sinon créé avec les services de l'app.
  final BecomeMerchantViewModel? viewModel;

  @override
  State<BecomeMerchantView> createState() => _BecomeMerchantViewState();
}

class _BecomeMerchantViewState extends State<BecomeMerchantView> {
  late final BecomeMerchantViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        BecomeMerchantViewModel(
          repository: sl<MerchantRepository>(),
          photos: sl<PhotoService>(),
        );
    _viewModel.onEvent = (type, _) {
      if (type != RessourceViewModelEventType.success) return;
      // L'écran de confirmation remplace le formulaire : « retour » revient à l'accueil.
      replace(
        Routes.merchantStatus,
        arguments: MerchantInfo(
          status: MerchantStatus.pending,
          shopName: _viewModel.shopName.trim(),
          location: _viewModel.location.trim(),
        ),
      );
    };
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _choose(MerchantPiece piece) async {
    final source = await showModalBottomSheet<PhotoSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('source_camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(context, PhotoSource.camera),
            ),
            ListTile(
              key: const ValueKey('source_gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir dans la galerie'),
              onTap: () => Navigator.pop(context, PhotoSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    await _viewModel.pick(piece, source);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<BecomeMerchantViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(title: const Text('Devenir marchand')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const Text(
                  'Encaissez avec votre QR code 2W.',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const ValueKey('shop_name'),
                  enabled: !vm.isSubmitting,
                  onChanged: vm.setShopName,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [LengthLimitingTextInputFormatter(80)],
                  decoration: const InputDecoration(
                    labelText: 'Nom de la boutique',
                    hintText: 'Boutique Ama',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  key: const ValueKey('location'),
                  enabled: !vm.isSubmitting,
                  onChanged: vm.setLocation,
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [LengthLimitingTextInputFormatter(120)],
                  decoration: const InputDecoration(
                    labelText: 'Lieu',
                    hintText: 'Grand Marché, Lomé',
                  ),
                ),
                const SizedBox(height: 20),
                PieceTile(
                  key: const ValueKey('piece_id_front'),
                  icon: Icons.badge_outlined,
                  label: 'CNI recto',
                  actionLabel: 'Ajouter',
                  bytes: vm.bytesOf(MerchantPiece.idFront),
                  onTap: vm.isSubmitting
                      ? () {}
                      : () => _choose(MerchantPiece.idFront),
                ),
                const SizedBox(height: 10),
                PieceTile(
                  key: const ValueKey('piece_id_back'),
                  icon: Icons.badge_outlined,
                  label: 'CNI verso',
                  actionLabel: 'Ajouter',
                  bytes: vm.bytesOf(MerchantPiece.idBack),
                  onTap: vm.isSubmitting
                      ? () {}
                      : () => _choose(MerchantPiece.idBack),
                ),
                const SizedBox(height: 10),
                PieceTile(
                  key: const ValueKey('piece_photo'),
                  icon: Icons.photo_camera_outlined,
                  label: 'Votre photo',
                  actionLabel: 'Prendre une photo',
                  bytes: vm.bytesOf(MerchantPiece.photo),
                  onTap: vm.isSubmitting
                      ? () {}
                      : () => _choose(MerchantPiece.photo),
                ),
                const SizedBox(height: 16),
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Vos documents ne sont visibles que par l\'équipe 2W.',
                        style: TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                if (vm.error != null) ...[
                  const SizedBox(height: 14),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      vm.error!,
                      key: const ValueKey('merchant_error'),
                      style: const TextStyle(
                        color: AppColors.debit,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  key: const ValueKey('send_merchant'),
                  onPressed: vm.canSubmit ? vm.submit : null,
                  child: vm.isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Envoyer'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Le bouton s\'active quand les 3 pièces sont ajoutées.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

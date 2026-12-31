import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../repositories/auth_repository.dart';
import '../view_model/pin_setup_view_model.dart';
import '../widgets/pin_setup_body.dart';

/// Écran 6 : « Nouveau PIN », après une réinitialisation par World-Wallet.
class NewPinView extends StatefulWidget {
  const NewPinView({required this.currentPin, super.key});

  /// Le PIN temporaire qui vient de servir à se connecter.
  final String currentPin;

  @override
  State<NewPinView> createState() => _NewPinViewState();
}

class _NewPinViewState extends State<NewPinView> {
  late final PinSetupViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final repository = sl<AuthRepository>();
    _viewModel = PinSetupViewModel(
      submit: (pin) =>
          repository.changePin(currentPin: widget.currentPin, newPin: pin),
    )..onEvent = _onEvent;
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (!mounted) return;
    if (type == RessourceViewModelEventType.success) {
      offAll(Routes.home);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<PinSetupViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(title: const Text('Nouveau PIN')),
          body: PinSetupBody(
            viewModel: vm,
            title: 'Choisissez votre PIN',
            subtitle: '4 chiffres, à garder secret.',
            banner: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.primaryBorder),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_reset_rounded,
                    size: 20,
                    color: AppColors.primaryDark,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Votre PIN a été réinitialisé. Choisissez-en un nouveau.',
                      style: TextStyle(
                        color: AppColors.primaryDark,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

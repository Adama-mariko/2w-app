import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../auth/widgets/auth_message.dart';
import '../../auth/widgets/pin_dots.dart';
import '../../auth/widgets/pin_pad.dart';
import '../view_model/change_pin_view_model.dart';

/// « Changer mon code PIN » : PIN actuel, nouveau PIN, confirmation.
class ChangePinView extends StatefulWidget {
  const ChangePinView({this.viewModel, super.key});

  final ChangePinViewModel? viewModel;

  @override
  State<ChangePinView> createState() => _ChangePinViewState();
}

class _ChangePinViewState extends State<ChangePinView> {
  late final ChangePinViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        ChangePinViewModel(
          submit: (current, next) =>
              sl<AuthRepository>().changePin(currentPin: current, newPin: next),
        );
    _viewModel.onEvent = _onEvent;
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (!mounted || type != RessourceViewModelEventType.success) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Votre code PIN a été modifié.')),
    );
    Get.back<void>();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  (String, String) _texts(ChangePinStep step) => switch (step) {
    ChangePinStep.current => (
      'Votre PIN actuel',
      'Saisissez le code que vous utilisez aujourd\'hui.',
    ),
    ChangePinStep.choose => (
      'Nouveau PIN',
      'Choisissez 4 chiffres, à garder secrets.',
    ),
    ChangePinStep.confirm => (
      'Confirmez le nouveau PIN',
      'Saisissez-le une seconde fois.',
    ),
  };

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<ChangePinViewModel>(
        builder: (context, vm, _) {
          final (title, subtitle) = _texts(vm.step);
          return Scaffold(
            appBar: AppBar(
              centerTitle: true,
              title: const Text('Changer mon code PIN'),
            ),
            body: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                      child: Column(
                        children: [
                          Text(
                            'Étape ${vm.step.index + 1} sur 3',
                            key: const ValueKey('pin_step'),
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            title,
                            key: const ValueKey('pin_title'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.4,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 28),
                          PinDots(
                            filled: vm.entry.length,
                            hasError: vm.message != null,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            height: 48,
                            child: vm.isLoading
                                ? const Center(
                                    child: SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  )
                                : vm.message != null
                                ? AuthErrorText(vm.message!)
                                : null,
                          ),
                          const Spacer(),
                          PinPad(
                            enabled: !vm.isLoading,
                            onDigit: vm.addDigit,
                            onDelete: vm.deleteDigit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

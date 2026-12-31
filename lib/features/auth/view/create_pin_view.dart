import 'package:dartz/dartz.dart' show unit;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/utils/phone_utils.dart';
import '../repositories/auth_repository.dart';
import '../view_model/pin_setup_view_model.dart';
import '../widgets/pin_setup_body.dart';

/// Écran 3 : « Création du code PIN » (inscription en fin de saisie).
class CreatePinView extends StatefulWidget {
  const CreatePinView({required this.name, required this.phone, super.key});

  final String name;

  /// Les 8 chiffres saisis, sans +228.
  final String phone;

  @override
  State<CreatePinView> createState() => _CreatePinViewState();
}

class _CreatePinViewState extends State<CreatePinView> {
  late final PinSetupViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    final repository = sl<AuthRepository>();
    _viewModel = PinSetupViewModel(
      submit: (pin) async {
        final result = await repository.register(
          name: widget.name,
          phone: toInternationalPhone(widget.phone),
          pin: pin,
        );
        return result.map((_) => unit);
      },
    )..onEvent = _onEvent;
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (!mounted) return;
    if (type == RessourceViewModelEventType.success) {
      offAll(Routes.home);
      return;
    }
    switch (error?.id) {
      case 'phone_already_registered':
        offAll(
          Routes.login,
          arguments: 'Ce numéro a déjà un compte 2W. Connectez-vous.',
        );
      case 'invalid_input':
        offAll(Routes.register, arguments: error?.message);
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
          appBar: AppBar(title: const Text('Code PIN')),
          body: PinSetupBody(
            viewModel: vm,
            title: 'Choisissez votre PIN',
            subtitle:
                '4 chiffres, à garder secret.\nIl servira à vous connecter et à valider vos paiements.',
          ),
        ),
      ),
    );
  }
}

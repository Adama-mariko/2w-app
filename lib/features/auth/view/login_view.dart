import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../repositories/auth_repository.dart';
import '../view_model/login_view_model.dart';
import '../widgets/auth_message.dart';
import '../widgets/phone_field.dart';
import '../widgets/pin_dots.dart';
import '../widgets/pin_pad.dart';

/// Écran 4 : « Bon retour 👋 » (numéro + PIN).
class LoginView extends StatefulWidget {
  const LoginView({this.message, super.key});

  final String? message;

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  late final LoginViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = LoginViewModel(repository: sl<AuthRepository>())
      ..onEvent = _onEvent;
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (!mounted) return;

    if (type == RessourceViewModelEventType.success) {
      final result = _viewModel.result;
      final pin = _viewModel.takeAcceptedPin();
      if (result == null) return;
      if (result.mustChangePin && pin != null) {
        offAll(Routes.newPin, arguments: pin);
      } else {
        offAll(Routes.home);
      }
      return;
    }

    switch (error?.id) {
      case 'pin_incorrect':
        final left = error?.extras['attemptsLeft'];
        push(Routes.pinIncorrect, arguments: left is num ? left.toInt() : 0);
      case 'account_locked':
        final until = error?.extras['lockedUntil'];
        push(
          Routes.accountLocked,
          arguments: until is num ? until.toInt() : null,
        );
      case 'account_blocked':
        push(Routes.accountBlocked);
    }
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Les erreurs qui ont leur propre écran ne s'affichent pas en plus sous le clavier.
  bool _showInline(NetworkError error) => !const {
    'pin_incorrect',
    'account_locked',
    'account_blocked',
  }.contains(error.id);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<LoginViewModel>(
        builder: (context, vm, _) {
          final error = vm.error;
          return Scaffold(
            body: SafeArea(
              // Défilable : le clavier système ou un petit écran ne coupent plus le PIN.
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bon retour 👋',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink,
                            ),
                          ),
                          if (widget.message != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              widget.message!,
                              style: const TextStyle(
                                color: AppColors.primaryDark,
                              ),
                            ),
                          ],
                          const SizedBox(height: 28),
                          const Text(
                            'Numéro de téléphone',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          PhoneField(
                            key: const ValueKey('login_phone'),
                            textInputAction: TextInputAction.done,
                            onChanged: vm.setPhone,
                          ),
                          const SizedBox(height: 24),
                          const Center(
                            child: Text(
                              'Votre code PIN',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          PinDots(
                            filled: vm.pin.length,
                            hasError: error != null && _showInline(error),
                          ),
                          SizedBox(
                            height: 44,
                            child: Center(
                              child: vm.isLoading
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    )
                                  : (error != null && _showInline(error))
                                  ? AuthErrorText(error.message)
                                  : null,
                            ),
                          ),
                          const Spacer(),
                          PinPad(
                            enabled: !vm.isLoading,
                            onDigit: vm.addDigit,
                            onDelete: vm.deleteDigit,
                          ),
                          Center(
                            child: TextButton(
                              onPressed: () => push(Routes.forgotPin),
                              child: const Text(
                                'PIN oublié ?',
                                style: TextStyle(color: AppColors.primaryDark),
                              ),
                            ),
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

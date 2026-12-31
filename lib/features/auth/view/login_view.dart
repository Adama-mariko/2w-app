import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/phone_utils.dart';
import '../repositories/auth_repository.dart';
import '../view_model/login_view_model.dart';
import '../widgets/auth_message.dart';
import '../widgets/phone_field.dart';
import '../widgets/pin_dots.dart';
import '../widgets/pin_pad.dart';

/// Écran 4 : « Bon retour 👋 » en deux étapes : le numéro, puis le code PIN.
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
          final onPin = vm.step == LoginStep.pin;
          return PopScope(
            // Sur l'étape du PIN, « retour » revient au numéro au lieu de quitter l'écran.
            canPop: !onPin,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && onPin) vm.changePhone();
            },
            child: Scaffold(
              body: SafeArea(
                // Défilable : le clavier système ou un petit écran ne coupent rien.
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 40, 24, 16),
                        child: onPin
                            ? _PinStep(viewModel: vm, showInline: _showInline)
                            : _PhoneStep(
                                viewModel: vm,
                                message: widget.message,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Étape 1 : le numéro de téléphone et le bouton « Se connecter ».
class _PhoneStep extends StatelessWidget {
  const _PhoneStep({required this.viewModel, this.message});

  final LoginViewModel viewModel;
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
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
        if (message != null) ...[
          const SizedBox(height: 8),
          Text(message!, style: const TextStyle(color: AppColors.primaryDark)),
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
          onChanged: viewModel.setPhone,
          onSubmitted: (_) => viewModel.continueToPin(),
        ),
        if (viewModel.error != null) ...[
          const SizedBox(height: 12),
          AuthErrorText(viewModel.error!.message),
        ],
        const SizedBox(height: 24),
        FilledButton(
          key: const ValueKey('login_continue'),
          onPressed: viewModel.canContinue && !viewModel.isLoading
              ? viewModel.continueToPin
              : null,
          child: viewModel.isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text('Se connecter'),
        ),
        if (viewModel.hasNoAccount) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            key: const ValueKey('login_create_account'),
            onPressed: () => offAll(Routes.register),
            child: const Text('Créer mon compte'),
          ),
        ],
        const Spacer(),
        Center(
          child: TextButton(
            onPressed: () => offAll(Routes.register),
            child: const Text(
              'Pas encore de compte ? Créer mon compte',
              style: TextStyle(color: AppColors.primaryDark),
            ),
          ),
        ),
      ],
    );
  }
}

/// Étape 2 : le code PIN au clavier, sans bouton (la connexion part au 4e chiffre).
class _PinStep extends StatelessWidget {
  const _PinStep({required this.viewModel, required this.showInline});

  final LoginViewModel viewModel;
  final bool Function(NetworkError error) showInline;

  @override
  Widget build(BuildContext context) {
    final error = viewModel.error;
    final inlineError = error != null && showInline(error);

    return Column(
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('login_change_phone'),
            onPressed: viewModel.isLoading ? null : viewModel.changePhone,
            icon: const Icon(Icons.arrow_back, size: 18),
            label: Text(
              formatInternationalPhone(toInternationalPhone(viewModel.phone)),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              padding: EdgeInsets.zero,
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Votre code PIN',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Saisissez vos 4 chiffres.',
          style: TextStyle(fontSize: 15, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 28),
        PinDots(filled: viewModel.pin.length, hasError: inlineError),
        SizedBox(
          height: 44,
          child: Center(
            child: viewModel.isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : inlineError
                ? AuthErrorText(error.message)
                : null,
          ),
        ),
        const Spacer(),
        PinPad(
          enabled: !viewModel.isLoading,
          onDigit: viewModel.addDigit,
          onDelete: viewModel.deleteDigit,
        ),
        Center(
          child: TextButton(
            key: const ValueKey('login_forgot_pin'),
            onPressed: () => push(Routes.forgotPin),
            child: const Text(
              'PIN oublié ?',
              style: TextStyle(color: AppColors.primaryDark),
            ),
          ),
        ),
      ],
    );
  }
}

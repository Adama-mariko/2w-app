import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_logo.dart';
import '../../../core/widgets/centered_scroll.dart';
import '../view_model/register_view_model.dart';
import '../widgets/phone_field.dart';

/// Écran 2 : « Créer mon compte ».
class RegisterView extends StatefulWidget {
  const RegisterView({this.message, super.key});

  /// Message à afficher en haut (par exemple une erreur du serveur au retour).
  final String? message;

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final RegisterViewModel _viewModel = RegisterViewModel();
  final FocusNode _phoneFocus = FocusNode();

  @override
  void dispose() {
    _viewModel.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  void _continue() {
    if (!_viewModel.canContinue) return;
    FocusScope.of(context).unfocus();
    push(
      Routes.createPin,
      arguments: {'name': _viewModel.name.trim(), 'phone': _viewModel.phone},
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<RegisterViewModel>(
        builder: (context, vm, _) => Scaffold(
          body: SafeArea(
            child: CenteredScroll(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: BrandLogo(size: 56)),
                  const SizedBox(height: 24),
                  const Text(
                    'Créer mon compte',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Quelques secondes suffisent.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (widget.message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      widget.message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.debit),
                    ),
                  ],
                  const SizedBox(height: 32),
                  const _Label('Nom complet'),
                  TextField(
                    key: const ValueKey('register_name'),
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.name],
                    maxLength: 80,
                    onChanged: vm.setName,
                    onSubmitted: (_) => _phoneFocus.requestFocus(),
                    decoration: const InputDecoration(
                      hintText: 'Kofi Mensah',
                      counterText: '',
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _Label('Numéro de téléphone'),
                  PhoneField(
                    key: const ValueKey('register_phone'),
                    focusNode: _phoneFocus,
                    textInputAction: TextInputAction.done,
                    onChanged: vm.setPhone,
                    onSubmitted: (_) => _continue(),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Vous choisirez ensuite un code PIN à 4 chiffres.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    key: const ValueKey('register_continue'),
                    onPressed: vm.canContinue ? _continue : null,
                    child: const Text('Continuer'),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: TextButton(
                      onPressed: () => offAll(Routes.login),
                      child: const Text(
                        "J'ai déjà un compte · Se connecter",
                        style: TextStyle(color: AppColors.primaryDark),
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

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

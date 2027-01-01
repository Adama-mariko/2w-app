import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../auth/widgets/pin_dots.dart';
import '../../auth/widgets/pin_pad.dart';
import '../models/payment_draft.dart';
import '../repositories/pay_repository.dart';
import '../view_model/confirm_payment_view_model.dart';
import '../view_model/pay_error_router.dart';

/// Écran 13 : récapitulatif du paiement, puis validation par le PIN.
/// Le clavier se bloque dès le 4e chiffre : impossible de payer deux fois.
class ConfirmView extends StatefulWidget {
  const ConfirmView({required this.draft, this.viewModel, super.key});

  final PaymentDraft draft;
  final ConfirmPaymentViewModel? viewModel;

  @override
  State<ConfirmView> createState() => _ConfirmViewState();
}

class _ConfirmViewState extends State<ConfirmView> {
  late final ConfirmPaymentViewModel _viewModel;
  String? _message;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        ConfirmPaymentViewModel(
          repository: sl<PayRepository>(),
          draft: widget.draft,
        );
    _viewModel.onEvent = _onEvent;
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (!mounted) return;
    if (type == RessourceViewModelEventType.success) {
      // Le reçu remplace la confirmation : « retour » ne peut pas rejouer le paiement.
      replace(Routes.paySuccess, arguments: _viewModel.receipt);
      return;
    }
    final target = payErrorTarget(error!, widget.draft);
    if (target == null) {
      setState(() => _message = error.message);
      return;
    }
    setState(() => _message = null);
    if (target.route == PayErrorRoutes.login) {
      offAll(Routes.login);
      return;
    }
    push(target.route, arguments: target.arguments);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<ConfirmPaymentViewModel>(
        builder: (context, vm, _) => PopScope(
          // Pendant l'envoi, on ne quitte pas l'écran : le résultat doit être vu.
          canPop: !vm.isPaying,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Confirmer'),
              automaticallyImplyLeading: !vm.isPaying,
            ),
            body: SafeArea(
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                      child: Column(
                        children: [
                          const Text(
                            'Vous allez payer',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                          const SizedBox(height: 6),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatFcfa(draft.amount),
                              key: const ValueKey('confirm_amount'),
                              style: const TextStyle(
                                fontSize: 38,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'À ${draft.merchant.shopName}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F7F7),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              children: [
                                _Row(
                                  label: 'ID marchand',
                                  value: draft.merchant.merchantCode,
                                ),
                                const _Row(label: 'Frais', value: '0 FCFA'),
                                if (vm.balanceAfter != null)
                                  _Row(
                                    label: 'Solde après',
                                    value: formatFcfa(vm.balanceAfter!),
                                    valueKey: const ValueKey('balance_after'),
                                  ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'Validez avec votre PIN',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          PinDots(
                            filled: vm.pin.length,
                            hasError: _message != null,
                          ),
                          SizedBox(
                            height: 40,
                            child: vm.isPaying
                                ? const Center(
                                    child: SizedBox(
                                      key: ValueKey('paying'),
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                  )
                                : _message == null
                                ? null
                                : Center(
                                    child: Text(
                                      _message!,
                                      key: const ValueKey('confirm_error'),
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.debit,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                          ),
                          PinPad(
                            onDigit: vm.addDigit,
                            onDelete: vm.delete,
                            enabled: !vm.isPaying,
                          ),
                        ],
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

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.valueKey});

  final String label;
  final String value;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              key: valueKey,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

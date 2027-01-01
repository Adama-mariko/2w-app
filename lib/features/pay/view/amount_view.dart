import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/amount_format.dart';
import '../../auth/repositories/auth_repository.dart';
import '../models/payment_draft.dart';
import '../view_model/amount_view_model.dart';
import '../widgets/amount_pad.dart';
import '../widgets/merchant_avatar.dart';

/// Écran 12 : le montant à payer, avec des montants rapides et le solde disponible.
class AmountView extends StatefulWidget {
  const AmountView({required this.draft, this.viewModel, super.key});

  final PaymentDraft draft;
  final AmountViewModel? viewModel;

  @override
  State<AmountView> createState() => _AmountViewState();
}

class _AmountViewState extends State<AmountView> {
  late final AmountViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ?? AmountViewModel(auth: sl<AuthRepository>());
    _viewModel.loadBalance();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  void _continue() {
    Get.toNamed<void>(
      Routes.payConfirm,
      arguments: PaymentDraft(
        merchant: widget.draft.merchant,
        amount: _viewModel.amount,
        balance: _viewModel.balance,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final merchant = widget.draft.merchant;
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<AmountViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(title: const Text('Payer')),
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF6F6F6),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              MerchantAvatar(initials: merchant.initials),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      merchant.shopName,
                                      style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      merchant.location.isEmpty
                                          ? merchant.merchantCode
                                          : '${merchant.merchantCode} · '
                                                '${merchant.location}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.verified_rounded,
                                color: AppColors.credit,
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        const Text(
                          'Montant à payer',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatFcfa(vm.amount),
                            key: const ValueKey('amount_display'),
                            style: TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: vm.amount == 0
                                  ? AppColors.textMuted
                                  : AppColors.ink,
                            ),
                          ),
                        ),
                        if (vm.balance != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            'Solde disponible ${formatFcfa(vm.balance!)}',
                            key: const ValueKey('available_balance'),
                            style: const TextStyle(
                              color: AppColors.credit,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final quick in AmountViewModel.quickAmounts)
                              ActionChip(
                                key: ValueKey('quick_$quick'),
                                label: Text(formatAmount(quick)),
                                backgroundColor: Colors.white,
                                labelStyle: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: vm.amount == quick
                                      ? AppColors.primary
                                      : AppColors.ink,
                                ),
                                shape: const StadiumBorder(),
                                side: BorderSide(
                                  color: vm.amount == quick
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: vm.amount == quick ? 1.5 : 1,
                                ),
                                onPressed: () => vm.setQuick(quick),
                              ),
                          ],
                        ),
                        const Spacer(),
                        AmountPad(
                          onDigit: vm.addDigit,
                          onThousands: vm.addThousands,
                          onDelete: vm.delete,
                        ),
                        const SizedBox(height: 8),
                        FilledButton(
                          key: const ValueKey('continue'),
                          onPressed: vm.canContinue ? _continue : null,
                          child: const Text('Continuer'),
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
    );
  }
}

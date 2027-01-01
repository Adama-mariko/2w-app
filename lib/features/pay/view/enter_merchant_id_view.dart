import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/network/network_injection_container.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../models/merchant_code.dart';
import '../models/merchant_preview.dart';
import '../models/payment_draft.dart';
import '../repositories/pay_repository.dart';
import '../view_model/enter_merchant_id_view_model.dart';
import '../widgets/merchant_avatar.dart';

/// Écran 11 : saisie de l'ID marchand. La boutique s'affiche aussitôt ; les marchands récents
/// sont proposés.
class EnterMerchantIdView extends StatefulWidget {
  const EnterMerchantIdView({this.viewModel, super.key});

  final EnterMerchantIdViewModel? viewModel;

  @override
  State<EnterMerchantIdView> createState() => _EnterMerchantIdViewState();
}

class _EnterMerchantIdViewState extends State<EnterMerchantIdView> {
  late final EnterMerchantIdViewModel _viewModel;
  final TextEditingController _field = TextEditingController();

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        EnterMerchantIdViewModel(repository: sl<PayRepository>());
    _viewModel.onEvent = _onEvent;
  }

  @override
  void dispose() {
    _field.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onEvent(RessourceViewModelEventType type, NetworkError? error) {
    if (type == RessourceViewModelEventType.success) {
      Get.toNamed<void>(
        Routes.payAmount,
        arguments: PaymentDraft(merchant: _viewModel.preview!),
      );
    } else if (error?.id == 'merchant_not_found') {
      Get.toNamed<void>(
        Routes.payMerchantNotFound,
        arguments: _viewModel.merchantCode,
      );
    }
  }

  void _pickRecent(MerchantPreview merchant) {
    _viewModel.useRecent(merchant);
    _field.text = _viewModel.digits;
    _field.selection = TextSelection.collapsed(offset: _field.text.length);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<EnterMerchantIdViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(title: const Text('Saisie ID')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                const Text(
                  'Entrez l\'ID affiché par le marchand.',
                  style: TextStyle(
                    fontSize: 16,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  key: const ValueKey('merchant_id_field'),
                  controller: _field,
                  onChanged: vm.setDigits,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(
                      EnterMerchantIdViewModel.maxDigits,
                    ),
                  ],
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'ID marchand',
                    hintText: '001',
                    prefixIcon: Icon(Icons.storefront_outlined),
                    prefixText: '$merchantCodePrefix ',
                    prefixStyle: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                if (vm.isLookingUp)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                  )
                else if (vm.preview != null)
                  _PreviewCard(merchant: vm.preview!)
                else if (vm.notFound)
                  const Text(
                    'Aucun marchand validé ne correspond à cet ID.',
                    key: ValueKey('id_not_found'),
                    style: TextStyle(color: AppColors.debit, fontSize: 14),
                  )
                else if (vm.error != null)
                  Text(
                    vm.error!,
                    key: const ValueKey('id_error'),
                    style: const TextStyle(
                      color: AppColors.debit,
                      fontSize: 14,
                    ),
                  ),
                if (vm.recents.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Récents',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final merchant in vm.recents)
                    _RecentTile(
                      merchant: merchant,
                      onTap: () => _pickRecent(merchant),
                    ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  key: const ValueKey('continue'),
                  onPressed: vm.canContinue ? vm.submit : null,
                  child: const Text('Continuer'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({required this.merchant});

  final MerchantPreview merchant;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('merchant_preview'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF9F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFBFE5CB)),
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
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        merchant.location.isEmpty
                            ? 'Marchand vérifié'
                            : '${merchant.location} · Marchand vérifié',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 16,
                      color: AppColors.credit,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTile extends StatelessWidget {
  const _RecentTile({required this.merchant, required this.onTap});

  final MerchantPreview merchant;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey('recent_${merchant.merchantCode}'),
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: MerchantAvatar(initials: merchant.initials),
      title: Text(
        merchant.shopName,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(merchant.merchantCode),
    );
  }
}

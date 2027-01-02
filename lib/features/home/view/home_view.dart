import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../notifications/services/push_service.dart';
import '../models/transaction_item.dart';
import '../repositories/home_repository.dart';
import '../view_model/home_view_model.dart';
import '../widgets/account_card.dart';
import '../widgets/home_header.dart';
import '../widgets/info_banner.dart';
import '../widgets/shortcut_tile.dart';
import '../widgets/transaction_tile.dart';

/// Écrans 7, 8 et 9 : l'accueil, dans ses trois états.
class HomeView extends StatefulWidget {
  const HomeView({this.onSeeAllTransactions, this.viewModel, super.key});

  /// « Voir tout » : ouvre l'onglet Historique.
  final VoidCallback? onSeeAllTransactions;

  /// Pour les tests ; sinon créé avec les dépôts de l'app.
  final HomeViewModel? viewModel;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  late final HomeViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        HomeViewModel(
          auth: sl<AuthRepository>(),
          home: sl<HomeRepository>(),
          preferences: sl<AppPreferences>(),
        );
    WidgetsBinding.instance.addObserver(this);
    _viewModel.load();
    // Autorisation et jeton FCM : « Cash reçu » arrive même application fermée.
    if (sl.isRegistered<PushService>() &&
        sl<AppPreferences>().notificationsEnabled) {
      unawaited(sl<PushService>().register());
    }
  }

  /// Au retour dans l'app (solde crédité par l'admin, paiement reçu…), on relit tout.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _viewModel.load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  void _soon(String title) => push(Routes.comingSoon, arguments: title);

  /// Ouvre un écran, puis relit tout au retour : un paiement a pu changer le solde.
  Future<void> _openAndReload(String route) async {
    await Get.toNamed<void>(route);
    if (mounted) await _viewModel.load();
  }

  /// Onboarding marchand : formulaire s'il n'y a pas de demande, sinon son état.
  /// Au retour, on relit tout : la demande a pu être envoyée.
  Future<void> _openMerchantSpace() async {
    final merchant = _viewModel.merchant;
    await Get.toNamed<void>(
      merchant == null ? Routes.becomeMerchant : Routes.merchantStatus,
      arguments: merchant,
    );
    if (mounted) await _viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<HomeViewModel>(
        builder: (context, vm, _) {
          if (!vm.hasLoaded) {
            return const Center(child: CircularProgressIndicator());
          }
          return SafeArea(
            child: RefreshIndicator(
              onRefresh: vm.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                children: [
                  HomeHeader(
                    name: vm.profile?.name ?? '',
                    unreadCount: vm.unreadCount,
                    onNotifications: () => _openAndReload(Routes.notifications),
                    onProfile: () => _openAndReload(Routes.profile),
                  ),
                  if (vm.isOffline) ...[
                    const SizedBox(height: 12),
                    const _OfflineNotice(),
                  ],
                  const SizedBox(height: 16),
                  AccountCard(
                    state: vm.accountState,
                    balance: vm.profile?.balance ?? 0,
                    balanceHidden: vm.balanceHidden,
                    onToggleBalance: vm.toggleBalance,
                    userCode: vm.profile?.userCode ?? '',
                    merchantCode: vm.merchant?.merchantCode,
                    onQr: () => _openAndReload(Routes.merchantQr),
                  ),
                  if (vm.accountState == HomeAccountState.merchantPending) ...[
                    const SizedBox(height: 12),
                    PendingBanner(shopName: vm.merchant?.shopName ?? ''),
                  ],
                  if (vm.hasZeroBalance) ...[
                    const SizedBox(height: 12),
                    const InfoBanner(
                      message:
                          'Votre solde est de 0 FCFA. World-Wallet va créditer '
                          'votre compte.',
                    ),
                  ],
                  const SizedBox(height: 20),
                  _Shortcuts(
                    validatedMerchant:
                        vm.accountState == HomeAccountState.merchantValidated,
                    onSoon: _soon,
                    onMerchantSpace: _openMerchantSpace,
                    onOpen: _openAndReload,
                  ),
                  const SizedBox(height: 24),
                  _TransactionsSection(
                    viewModel: vm,
                    onSeeAll: widget.onSeeAllTransactions,
                    onOpen: (item) =>
                        push(Routes.transactionDetail, arguments: item),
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

class _OfflineNotice extends StatelessWidget {
  const _OfflineNotice();

  @override
  Widget build(BuildContext context) {
    return const Row(
      key: ValueKey('offline_notice'),
      children: [
        Icon(Icons.cloud_off_outlined, size: 16, color: AppColors.textMuted),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Hors ligne : dernières données connues.',
            style: TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
        ),
      ],
    );
  }
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts({
    required this.validatedMerchant,
    required this.onSoon,
    required this.onMerchantSpace,
    required this.onOpen,
  });

  final bool validatedMerchant;
  final void Function(String title) onSoon;
  final VoidCallback onMerchantSpace;

  /// Ouvre un écran puis relit l'accueil au retour (le solde a pu changer).
  final void Function(String route) onOpen;

  @override
  Widget build(BuildContext context) {
    final tiles = <Widget>[
      ShortcutTile(
        icon: Icons.qr_code_scanner,
        dark: true,
        label: 'Payer\nQR code',
        onTap: () => onOpen(Routes.payScan),
      ),
      ShortcutTile(
        icon: Icons.keyboard_outlined,
        dark: true,
        label: 'Saisie\nID',
        onTap: () => onOpen(Routes.payEnterId),
      ),
      ShortcutTile(
        icon: Icons.insert_chart_outlined,
        label: 'Budget',
        onTap: () => onOpen(Routes.budget),
      ),
      ShortcutTile(
        icon: Icons.swap_horiz,
        label: 'Transférer',
        badge: 'Indisponible',
        onTap: () {},
      ),
      // Un marchand déjà validé n'a plus besoin du formulaire d'inscription marchand.
      if (!validatedMerchant)
        ShortcutTile(
          icon: Icons.storefront_outlined,
          label: 'Onboarding\nmarchand',
          onTap: onMerchantSpace,
        ),
      ShortcutTile(
        icon: Icons.share_outlined,
        label: 'Partager\nQR code',
        onTap: () => onOpen(Routes.merchantQr),
      ),
    ];

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 14,
      crossAxisSpacing: 8,
      childAspectRatio: 1.05,
      children: tiles,
    );
  }
}

class _TransactionsSection extends StatelessWidget {
  const _TransactionsSection({
    required this.viewModel,
    required this.onSeeAll,
    required this.onOpen,
  });

  final HomeViewModel viewModel;
  final VoidCallback? onSeeAll;
  final void Function(TransactionItem item) onOpen;

  @override
  Widget build(BuildContext context) {
    final items = viewModel.transactions;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Transactions',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('see_all'),
              onPressed: onSeeAll,
              child: const Text(
                'Voir tout',
                style: TextStyle(color: AppColors.primaryDark),
              ),
            ),
          ],
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Text(
              "Aucune transaction pour l'instant.",
              key: ValueKey('no_transactions'),
              style: TextStyle(color: AppColors.textMuted),
            ),
          )
        else
          for (final item in items)
            TransactionTile(
              item: item,
              now: viewModel.now,
              onTap: () => onOpen(item),
            ),
      ],
    );
  }
}

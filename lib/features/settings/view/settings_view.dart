import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/external_links.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../home/models/merchant_info.dart';
import '../../home/repositories/home_repository.dart';
import '../../notifications/services/push_service.dart';
import '../../profile/repositories/profile_repository.dart';
import '../../profile/widgets/user_avatar.dart';
import '../view_model/settings_view_model.dart';

/// Écran 27 : Paramètres (onglet de la barre du bas).
class SettingsView extends StatefulWidget {
  const SettingsView({
    this.active = true,
    this.viewModel,
    this.version,
    super.key,
  });

  /// Faux quand l'onglet n'est pas affiché : on relit le compte en redevenant actif
  /// (nom changé dans le profil, demande marchand validée…).
  final bool active;
  final SettingsViewModel? viewModel;

  /// Version affichée en bas ; lue sur l'app si elle n'est pas donnée (tests).
  final String? version;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final SettingsViewModel _viewModel;
  String _version = '';

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        SettingsViewModel(
          auth: sl<AuthRepository>(),
          home: sl<HomeRepository>(),
          profileRepository: sl<ProfileRepository>(),
          preferences: sl<AppPreferences>(),
          push: sl<PushService>(),
        );
    _viewModel.load();
    _version = widget.version ?? '';
    if (widget.version == null) unawaited(_readVersion());
  }

  Future<void> _readVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _version = info.version);
    } catch (_) {
      // La version n'est qu'un détail d'affichage.
    }
  }

  @override
  void didUpdateWidget(covariant SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) _viewModel.load();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  /// Ouvre un écran puis relit le compte au retour.
  Future<void> _open(String route, {Object? arguments}) async {
    await Get.toNamed<void>(route, arguments: arguments);
    if (mounted) await _viewModel.load();
  }

  Future<void> _merchantSpace() {
    final merchant = _viewModel.merchant;
    return _open(
      merchant == null ? Routes.becomeMerchant : Routes.merchantStatus,
      arguments: merchant,
    );
  }

  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Vous devrez saisir votre numéro et votre PIN pour revenir.',
        ),
        actions: [
          TextButton(
            key: const ValueKey('logout_cancel'),
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            key: const ValueKey('logout_confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.debit),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _viewModel.signOut();
    offAll(Routes.login);
  }

  void _language() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('2W est disponible en français pour le moment.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<SettingsViewModel>(
        builder: (context, vm, _) => Scaffold(
          appBar: AppBar(
            automaticallyImplyLeading: false,
            centerTitle: true,
            title: const Text('Paramètres'),
          ),
          body: SafeArea(
            child: !vm.hasLoaded
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                          children: [
                            _ProfileCard(
                              viewModel: vm,
                              onTap: () => _open(Routes.profile),
                            ),
                            const SizedBox(height: 12),
                            _SettingsRow(
                              rowKey: 'row_pin',
                              icon: Icons.lock_outline_rounded,
                              label: 'Changer mon code PIN',
                              onTap: () => _open(Routes.changePin),
                            ),
                            _SettingsRow(
                              rowKey: 'row_notifications',
                              icon: Icons.notifications_none_rounded,
                              label: 'Notifications',
                              trailing: Switch(
                                key: const ValueKey('switch_notifications'),
                                value: vm.notificationsEnabled,
                                onChanged: vm.setNotifications,
                              ),
                              onTap: () =>
                                  vm.setNotifications(!vm.notificationsEnabled),
                            ),
                            _SettingsRow(
                              rowKey: 'row_balance',
                              icon: Icons.visibility_outlined,
                              label: 'Masquer le solde par défaut',
                              trailing: Switch(
                                key: const ValueKey('switch_balance'),
                                value: vm.balanceHidden,
                                onChanged: vm.setBalanceHidden,
                              ),
                              onTap: () =>
                                  vm.setBalanceHidden(!vm.balanceHidden),
                            ),
                            _SettingsRow(
                              rowKey: 'row_merchant',
                              icon: Icons.storefront_outlined,
                              label: 'Mon compte marchand',
                              trailing: _MerchantBadge(merchant: vm.merchant),
                              onTap: _merchantSpace,
                            ),
                            _SettingsRow(
                              rowKey: 'row_language',
                              icon: Icons.language_rounded,
                              label: 'Langue',
                              value: 'Français',
                              onTap: _language,
                            ),
                            _SettingsRow(
                              rowKey: 'row_help',
                              icon: Icons.help_outline_rounded,
                              label: 'Aide et contact',
                              onTap: () => openWhatsApp(
                                'Bonjour, j\'ai besoin d\'aide sur l\'application 2W.',
                              ),
                            ),
                            _SettingsRow(
                              rowKey: 'row_terms',
                              icon: Icons.description_outlined,
                              label: 'Conditions d\'utilisation',
                              onTap: () => push(
                                Routes.comingSoon,
                                arguments: 'Conditions d\'utilisation',
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              key: const ValueKey('logout'),
                              onPressed: vm.isSigningOut ? null : _signOut,
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.debit,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 12,
                                ),
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              icon: const Icon(Icons.logout_rounded, size: 20),
                              label: const Text('Se déconnecter'),
                            ),
                            if (_version.isNotEmpty)
                              Text(
                                '2W · version $_version',
                                key: const ValueKey('app_version'),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                          ],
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

/// La carte grise du haut : photo, nom, numéro.
class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.viewModel, required this.onTap});

  final SettingsViewModel viewModel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = viewModel.profile;
    return Material(
      color: const Color(0xFFF6F6F6),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: const ValueKey('profile_card'),
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              UserAvatar(
                name: profile?.name ?? '',
                photo: viewModel.avatar,
                size: 56,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile?.name ?? 'Mon profil',
                      key: const ValueKey('settings_name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (profile != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        formatInternationalPhone(profile.phone),
                        key: const ValueKey('settings_phone'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.rowKey,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.trailing,
  });

  final String rowKey;
  final IconData icon;
  final String label;
  final String? value;
  final Widget? trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey(rowKey),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
            ),
            if (value != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  value!,
                  style: const TextStyle(color: AppColors.textMuted),
                ),
              ),
            ?trailing,
            const Icon(Icons.chevron_right, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// « Validé · 2W-WW001 », « En attente », « Refusé », « Suspendu » ; rien sans demande.
class _MerchantBadge extends StatelessWidget {
  const _MerchantBadge({required this.merchant});

  final MerchantInfo? merchant;

  @override
  Widget build(BuildContext context) {
    final info = merchant;
    if (info == null) return const SizedBox.shrink();
    final (label, background, foreground) = switch (info.status) {
      MerchantStatus.validated => (
        'Validé',
        AppColors.credit.withValues(alpha: 0.14),
        AppColors.credit,
      ),
      MerchantStatus.pending => (
        'En attente',
        AppColors.pendingBackground,
        AppColors.pendingText,
      ),
      MerchantStatus.rejected => (
        'Refusé',
        AppColors.debit.withValues(alpha: 0.12),
        AppColors.debit,
      ),
      MerchantStatus.suspended => (
        'Suspendu',
        AppColors.debit.withValues(alpha: 0.12),
        AppColors.debit,
      ),
    };
    final code = info.isValidated ? info.merchantCode ?? '' : '';
    return Flexible(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                key: const ValueKey('merchant_badge'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                ),
              ),
            ),
          ),
          if (code.isNotEmpty) ...[
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                code,
                key: const ValueKey('merchant_code'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

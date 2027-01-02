import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';

import '../../../core/network/network_injection_container.dart';
import '../../../core/services/photo_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/phone_utils.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../home/repositories/home_repository.dart';
import '../repositories/profile_repository.dart';
import '../view_model/profile_view_model.dart';
import '../widgets/user_avatar.dart';

/// Écran 28 : « Mon profil ». Photo (caméra), nom modifiable, numéro verrouillé.
class ProfileView extends StatefulWidget {
  const ProfileView({this.viewModel, super.key});

  final ProfileViewModel? viewModel;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  late final ProfileViewModel _viewModel;
  final TextEditingController _name = TextEditingController();
  bool _nameFilled = false;

  @override
  void initState() {
    super.initState();
    _viewModel =
        widget.viewModel ??
        ProfileViewModel(
          auth: sl<AuthRepository>(),
          home: sl<HomeRepository>(),
          repository: sl<ProfileRepository>(),
          photos: SystemCameraPhotoService(),
        );
    _viewModel.load();
  }

  @override
  void dispose() {
    _name.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final ok = await _viewModel.save();
    if (ok && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Profil enregistré.')));
      Get.back<void>();
    }
  }

  Future<void> _photoMenu() async {
    final vm = _viewModel;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('photo_take'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.of(context).pop('take'),
            ),
            if (vm.hasPhoto)
              ListTile(
                key: const ValueKey('photo_remove'),
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.debit,
                ),
                title: const Text(
                  'Supprimer la photo',
                  style: TextStyle(color: AppColors.debit),
                ),
                onTap: () => Navigator.of(context).pop('remove'),
              ),
          ],
        ),
      ),
    );
    if (choice == 'take') await vm.takePhoto();
    if (choice == 'remove') vm.removePhoto();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: _viewModel,
      child: Consumer<ProfileViewModel>(
        builder: (context, vm, _) {
          if (vm.hasLoaded && !_nameFilled) {
            _name.text = vm.name;
            _nameFilled = true;
          }
          return Scaffold(
            appBar: AppBar(centerTitle: true, title: const Text('Mon profil')),
            body: SafeArea(
              child: !vm.hasLoaded
                  ? const Center(child: CircularProgressIndicator())
                  : vm.profile == null
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Profil indisponible. Vérifiez votre connexion.',
                          key: ValueKey('profile_error'),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : _form(vm),
            ),
          );
        },
      ),
    );
  }

  Widget _form(ProfileViewModel vm) {
    final profile = vm.profile!;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    UserAvatar(
                      name: vm.name,
                      photo: vm.photo,
                      size: 96,
                      ring: true,
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Material(
                        color: AppColors.ink,
                        shape: const CircleBorder(),
                        child: InkWell(
                          key: const ValueKey('photo_button'),
                          customBorder: const CircleBorder(),
                          onTap: vm.isSaving ? null : _photoMenu,
                          child: const Padding(
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              Icons.photo_camera_rounded,
                              color: Colors.white,
                              size: 16,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                vm.cleanName.isEmpty ? profile.name : vm.cleanName,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    vm.roleLabel,
                    key: const ValueKey('role_badge'),
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const _Label('Nom complet'),
              TextField(
                key: const ValueKey('profile_name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                maxLength: 80,
                onChanged: vm.setName,
                decoration: InputDecoration(
                  counterText: '',
                  errorText: vm.nameValid
                      ? null
                      : 'Entrez votre nom (2 lettres minimum).',
                ),
              ),
              const SizedBox(height: 12),
              const _Label('Numéro'),
              _ReadOnlyField(
                fieldKey: 'profile_phone',
                value: formatInternationalPhone(profile.phone),
                trailing: const Icon(
                  Icons.lock_outline_rounded,
                  size: 18,
                  color: AppColors.textMuted,
                ),
              ),
              if (vm.shopLine != null) ...[
                const SizedBox(height: 12),
                const _Label('Boutique'),
                _ReadOnlyField(fieldKey: 'profile_shop', value: vm.shopLine!),
              ],
              if (profile.createdAt != null) ...[
                const SizedBox(height: 12),
                const _Label('Membre depuis'),
                _ReadOnlyField(
                  fieldKey: 'profile_since',
                  value: formatMonthYear(profile.createdAt!),
                ),
              ],
              if (vm.error != null) ...[
                const SizedBox(height: 12),
                Text(
                  vm.error!,
                  key: const ValueKey('profile_save_error'),
                  style: const TextStyle(color: AppColors.debit),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: FilledButton(
            key: const ValueKey('profile_save'),
            onPressed: vm.canSave ? _save : null,
            child: vm.isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Enregistrer'),
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

class _ReadOnlyField extends StatelessWidget {
  const _ReadOnlyField({
    required this.fieldKey,
    required this.value,
    this.trailing,
  });

  final String fieldKey;
  final String value;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 1.5),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              key: ValueKey(fieldKey),
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

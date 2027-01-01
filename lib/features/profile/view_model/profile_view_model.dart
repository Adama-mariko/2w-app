import 'dart:typed_data';

import '../../../core/camera/capture_guide.dart';
import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/services/photo_service.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../home/models/merchant_info.dart';
import '../../home/repositories/home_repository.dart';
import '../repositories/profile_repository.dart';
import '../repositories/profile_repository_impl.dart';

/// Écran 28 : le profil. Le nom et la photo se changent ; le numéro ne se change jamais.
class ProfileViewModel extends BaseViewModel {
  ProfileViewModel({
    required this.auth,
    required this.home,
    required this.repository,
    required this.photos,
  });

  final AuthRepository auth;
  final HomeRepository home;
  final ProfileRepository repository;
  final PhotoService photos;

  UserProfile? _profile;
  MerchantInfo? _merchant;
  Uint8List? _avatar;
  Uint8List? _newPhoto;
  bool _removePhoto = false;
  String _name = '';
  bool _loaded = false;
  bool _saving = false;
  String? _error;

  UserProfile? get profile => _profile;
  MerchantInfo? get merchant => _merchant;
  bool get hasLoaded => _loaded;
  bool get isSaving => _saving;
  String? get error => _error;
  String get name => _name;

  /// La photo à montrer : la nouvelle (pas encore enregistrée), sinon l'actuelle, sinon aucune.
  Uint8List? get photo => _removePhoto ? null : (_newPhoto ?? _avatar);
  bool get hasPhoto => photo != null;

  bool get isMerchant => _merchant?.isValidated ?? false;

  /// « Kofi Mensah · 2W-WW001 » pour un marchand validé, sinon `null`.
  String? get shopLine {
    final merchant = _merchant;
    if (merchant == null || !merchant.isValidated) return null;
    final code = merchant.merchantCode ?? '';
    return code.isEmpty ? merchant.shopName : '${merchant.shopName} · $code';
  }

  String get roleLabel => isMerchant ? 'Client · Marchand' : 'Client';

  String get cleanName => _name.trim().replaceAll(RegExp(r'\s+'), ' ');
  bool get nameValid => cleanName.length >= 2 && cleanName.length <= 80;

  bool get _changed =>
      cleanName != (_profile?.name ?? '') || _newPhoto != null || _removePhoto;

  bool get canSave => _loaded && !_saving && nameValid && _changed;

  Future<void> load() async {
    final results = await (auth.loadProfile(), home.loadMerchant()).wait;
    final (profile, merchant) = results;
    profile.fold((_) {}, (value) => _profile = value);
    merchant.fold((_) {}, (value) => _merchant = value);
    final current = _profile;
    if (current != null) {
      _name = current.name;
      _avatar = await repository.loadAvatar(current);
    }
    _loaded = true;
    notifyListeners();
  }

  void setName(String value) {
    _name = value;
    _error = null;
    notifyListeners();
  }

  /// Ouvre la caméra (selfie) ; la photo n'est enregistrée qu'avec « Enregistrer ».
  Future<void> takePhoto() async {
    if (_saving) return;
    try {
      final bytes = await photos.capture(CaptureGuide.selfie);
      if (bytes == null) return;
      _newPhoto = shrinkAvatar(bytes);
      _removePhoto = false;
      _error = null;
    } catch (_) {
      _error = 'La photo n\'a pas pu être utilisée. Réessayez.';
    }
    notifyListeners();
  }

  void removePhoto() {
    if (_saving) return;
    _newPhoto = null;
    _removePhoto = _avatar != null;
    notifyListeners();
  }

  /// Enregistre. Renvoie vrai si tout est à jour.
  Future<bool> save() async {
    if (!canSave) return false;
    _saving = true;
    _error = null;
    notifyListeners();

    final nameChanged = cleanName != (_profile?.name ?? '');
    final result = await repository.save(
      name: nameChanged ? cleanName : null,
      photo: _newPhoto,
      removePhoto: _removePhoto,
    );
    var ok = false;
    result.fold((error) => _error = error.message, (_) => ok = true);
    _saving = false;
    notifyListeners();
    return ok;
  }
}

import 'dart:async';
import 'dart:typed_data';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/repositories/auth_repository.dart';
import '../../home/models/merchant_info.dart';
import '../../home/repositories/home_repository.dart';
import '../../notifications/services/push_service.dart';
import '../../profile/repositories/profile_repository.dart';

/// Écran 27 : Paramètres. Les réglages de confort vivent sur le téléphone ; le compte vient du serveur.
class SettingsViewModel extends BaseViewModel {
  SettingsViewModel({
    required this.auth,
    required this.home,
    required this.profileRepository,
    required this.preferences,
    required this.push,
  }) : _notifications = preferences.notificationsEnabled,
       _balanceHidden = preferences.balanceHidden;

  final AuthRepository auth;
  final HomeRepository home;
  final ProfileRepository profileRepository;
  final AppPreferences preferences;
  final PushService push;

  UserProfile? _profile;
  MerchantInfo? _merchant;
  Uint8List? _avatar;
  bool _notifications;
  bool _balanceHidden;
  bool _loaded = false;
  bool _signingOut = false;

  UserProfile? get profile => _profile;
  MerchantInfo? get merchant => _merchant;
  Uint8List? get avatar => _avatar;
  bool get notificationsEnabled => _notifications;
  bool get balanceHidden => _balanceHidden;
  bool get hasLoaded => _loaded;
  bool get isSigningOut => _signingOut;

  Future<void> load() async {
    final results = await (auth.loadProfile(), home.loadMerchant()).wait;
    final (profile, merchant) = results;
    profile.fold((_) {}, (value) => _profile = value);
    merchant.fold((_) {}, (value) => _merchant = value);
    // Les réglages ont pu changer depuis l'accueil (œil du solde).
    _balanceHidden = preferences.balanceHidden;
    _notifications = preferences.notificationsEnabled;
    _loaded = true;
    notifyListeners();

    final current = _profile;
    if (current != null) {
      _avatar = await profileRepository.loadAvatar(current);
      notifyListeners();
    }
  }

  Future<void> setNotifications(bool value) async {
    if (_notifications == value) return;
    _notifications = value;
    notifyListeners();
    await preferences.setNotificationsEnabled(value);
    if (value) {
      await push.register();
    } else {
      await push.unregister();
    }
  }

  Future<void> setBalanceHidden(bool value) async {
    if (_balanceHidden == value) return;
    _balanceHidden = value;
    notifyListeners();
    await preferences.setBalanceHidden(value);
  }

  /// Retire le téléphone des notifications, ferme la session et efface le cache local.
  Future<void> signOut() async {
    if (_signingOut) return;
    _signingOut = true;
    notifyListeners();
    // Tant que la session est ouverte : sans cela l'API ne peut pas retirer le jeton.
    await push.unregister().timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    await auth.signOut();
    _signingOut = false;
    notifyListeners();
  }
}

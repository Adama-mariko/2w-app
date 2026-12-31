import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/preferences/app_preferences.dart';
import '../../auth/models/user_profile.dart';
import '../../auth/repositories/auth_repository.dart';
import '../models/merchant_info.dart';
import '../models/transaction_item.dart';
import '../repositories/home_repository.dart';

/// Les 3 états de l'accueil de la maquette (écrans 7, 8 et 9).
enum HomeAccountState {
  /// Utilisateur sans compte marchand validé : carte « Client ».
  client,

  /// Demande marchand envoyée : bandeau « Validation en cours ».
  merchantPending,

  /// Marchand validé : carte avec l'ID marchand et le QR code.
  merchantValidated,
}

class HomeViewModel extends BaseViewModel {
  HomeViewModel({
    required this.auth,
    required this.home,
    required this.preferences,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       _balanceHidden = preferences.balanceHidden;

  final AuthRepository auth;
  final HomeRepository home;
  final AppPreferences preferences;
  final DateTime Function() _clock;

  UserProfile? _profile;
  MerchantInfo? _merchant;
  List<TransactionItem> _transactions = const [];
  int _unread = 0;
  bool _balanceHidden;
  bool _offline = false;
  bool _loaded = false;

  UserProfile? get profile => _profile;
  MerchantInfo? get merchant => _merchant;
  List<TransactionItem> get transactions => _transactions;
  int get unreadCount => _unread;
  bool get balanceHidden => _balanceHidden;
  DateTime get now => _clock();

  /// Vrai quand au moins une lecture a échoué : on affiche alors la dernière version connue.
  bool get isOffline => _offline;

  /// Vrai dès que les données ont été chargées une première fois (même hors ligne).
  bool get hasLoaded => _loaded;

  HomeAccountState get accountState {
    final merchant = _merchant;
    if (merchant != null && merchant.isValidated) {
      return HomeAccountState.merchantValidated;
    }
    if (merchant != null && merchant.isPending) {
      return HomeAccountState.merchantPending;
    }
    return HomeAccountState.client;
  }

  /// Solde à 0 : le message « World-Wallet va créditer votre compte » s'affiche.
  bool get hasZeroBalance => (_profile?.balance ?? 0) == 0;

  Future<void> load() async {
    if (!_loaded) setLoading(true);

    final results = await (
      auth.loadProfile(),
      home.loadMerchant(),
      home.loadRecentTransactions(),
      home.loadUnreadCount(),
    ).wait;

    final (profile, merchant, transactions, unread) = results;
    var failed = false;

    profile.fold((_) => failed = true, (value) => _profile = value);
    merchant.fold((_) => failed = true, (value) => _merchant = value);
    transactions.fold((_) => failed = true, (value) => _transactions = value);
    unread.fold((_) => failed = true, (value) => _unread = value);

    _offline = failed;
    _loaded = true;
    setLoading(false);
    notifyListeners();
  }

  Future<void> toggleBalance() async {
    _balanceHidden = !_balanceHidden;
    notifyListeners();
    await preferences.setBalanceHidden(_balanceHidden);
  }
}

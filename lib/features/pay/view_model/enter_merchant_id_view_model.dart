import 'dart:async';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../models/merchant_code.dart';
import '../models/merchant_preview.dart';
import '../repositories/pay_repository.dart';

/// Écran 11 : le client tape l'ID du marchand, la boutique s'affiche aussitôt pour confirmer.
class EnterMerchantIdViewModel extends BaseViewModel {
  EnterMerchantIdViewModel({
    required this.repository,
    this.debounce = const Duration(milliseconds: 400),
  }) : _recents = repository.recentMerchants();

  final PayRepository repository;
  final Duration debounce;

  /// Au moins 3 chiffres après « 2W-WW » : la même règle que l'API.
  static const int minDigits = 3;
  static const int maxDigits = 6;

  final List<MerchantPreview> _recents;
  Timer? _timer;
  String _digits = '';
  MerchantPreview? _preview;
  bool _lookingUp = false;
  bool _notFound = false;
  String? _error;

  String get digits => _digits;
  List<MerchantPreview> get recents => _recents;
  MerchantPreview? get preview => _preview;
  bool get isLookingUp => _lookingUp;

  /// Vrai quand l'ID saisi ne correspond à aucun marchand validé.
  bool get notFound => _notFound;
  String? get error => _error;

  /// L'ID complet, une fois assez de chiffres saisis.
  String? get merchantCode =>
      _digits.length >= minDigits ? '$merchantCodePrefix$_digits' : null;

  bool get canContinue => merchantCode != null && !_lookingUp;

  void setDigits(String value) {
    final cleaned = value.replaceAll(RegExp(r'\D'), '');
    _digits = cleaned.length > maxDigits
        ? cleaned.substring(0, maxDigits)
        : cleaned;
    _preview = null;
    _notFound = false;
    _error = null;
    _timer?.cancel();
    final code = merchantCode;
    if (code != null) {
      _timer = Timer(debounce, () => _lookup(code));
    }
    notifyListeners();
  }

  /// Un marchand récent : on remplit l'ID et la boutique s'affiche.
  void useRecent(MerchantPreview merchant) {
    _timer?.cancel();
    _digits = merchant.merchantCode.startsWith(merchantCodePrefix)
        ? merchant.merchantCode.substring(merchantCodePrefix.length)
        : '';
    _preview = merchant;
    _notFound = false;
    _error = null;
    notifyListeners();
  }

  Future<void> _lookup(String code) async {
    _lookingUp = true;
    notifyListeners();
    final result = await repository.lookupMerchant(code);
    // Une saisie plus récente a pris le relais : ce résultat est périmé.
    if (code != merchantCode) return;
    _lookingUp = false;
    result.fold((failure) {
      _notFound = failure.id == 'merchant_not_found';
      _error = _notFound ? null : failure.message;
    }, (merchant) => _preview = merchant);
    notifyListeners();
  }

  /// « Continuer » : utilise la boutique déjà trouvée, sinon la cherche maintenant.
  Future<void> submit() async {
    final code = merchantCode;
    if (code == null || _lookingUp) return;
    _timer?.cancel();

    if (_preview?.merchantCode == code) {
      emit(RessourceViewModelEventType.success);
      return;
    }
    _lookingUp = true;
    notifyListeners();
    final result = await repository.lookupMerchant(code);
    _lookingUp = false;
    result.fold(
      (NetworkError failure) {
        _notFound = failure.id == 'merchant_not_found';
        _error = _notFound ? null : failure.message;
        notifyListeners();
        emit(RessourceViewModelEventType.error, failure);
      },
      (merchant) {
        _preview = merchant;
        notifyListeners();
        emit(RessourceViewModelEventType.success);
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

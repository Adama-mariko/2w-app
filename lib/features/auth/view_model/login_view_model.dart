import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/network_error.dart';
import '../../../core/utils/phone_utils.dart';
import '../models/login_result.dart';
import '../repositories/auth_repository.dart';

/// Les deux étapes de la connexion : d'abord le numéro, ensuite le PIN.
enum LoginStep { phone, pin }

/// Écran « Bon retour » en deux étapes : numéro, puis PIN.
class LoginViewModel extends BaseViewModel {
  LoginViewModel({required this.repository});

  final AuthRepository repository;

  LoginStep _step = LoginStep.phone;
  String _phone = '';
  String _pin = '';
  NetworkError? _error;
  LoginResult? _result;
  String? _lastPin;

  LoginStep get step => _step;
  String get phone => _phone;

  /// Le bouton « Se connecter » de la première étape : numéro de 8 chiffres.
  bool get canContinue => isValidLocalPhone(_phone);
  String get pin => _pin;
  NetworkError? get error => _error;
  LoginResult? get result => _result;

  void setPhone(String value) {
    _phone = digitsOnly(value);
    _error = null;
    notifyListeners();
  }

  /// Vrai quand le serveur a répondu que ce numéro n'a aucun compte.
  bool get hasNoAccount => _error?.id == noAccountId;

  static const String noAccountId = 'no_account';

  /// Étape 1 terminée : le serveur confirme que le compte existe, on passe au PIN.
  Future<void> continueToPin() async {
    if (!canContinue || isLoading || _step == LoginStep.pin) return;

    setLoading(true);
    final response = await repository.phoneHasAccount(
      toInternationalPhone(_phone),
    );
    setLoading(false);

    response.fold((error) => _error = error, (exists) {
      if (exists) {
        _step = LoginStep.pin;
        _pin = '';
        _error = null;
      } else {
        _error = const NetworkError(
          id: noAccountId,
          message: 'Aucun compte 2W avec ce numéro.',
        );
      }
    });
    notifyListeners();
  }

  /// Retour à l'étape du numéro pour le corriger.
  void changePhone() {
    if (isLoading) return;
    _step = LoginStep.phone;
    _pin = '';
    _error = null;
    notifyListeners();
  }

  void addDigit(String digit) {
    final locked =
        isLoading ||
        _step != LoginStep.pin ||
        _pin.length >= AppConfig.pinLength;
    if (locked) return;
    _error = null;
    _pin += digit;
    notifyListeners();
    if (_pin.length == AppConfig.pinLength) _submit();
  }

  void deleteDigit() {
    if (isLoading || _pin.isEmpty) return;
    _pin = _pin.substring(0, _pin.length - 1);
    notifyListeners();
  }

  Future<void> _submit() async {
    setLoading(true);
    final response = await repository.login(
      phone: toInternationalPhone(_phone),
      pin: _pin,
    );
    setLoading(false);

    // Le PIN ne reste jamais en mémoire plus longtemps que nécessaire.
    final typedPin = _pin;
    _pin = '';
    response.fold(
      (error) {
        _error = error;
        notifyListeners();
        emit(RessourceViewModelEventType.error, error);
      },
      (value) {
        _result = value;
        _lastPin = typedPin;
        notifyListeners();
        emit(RessourceViewModelEventType.success);
      },
    );
  }

  /// Le PIN qui vient d'être accepté : sert de « PIN actuel » pour le nouveau PIN.
  /// Lu une seule fois puis effacé.
  String? takeAcceptedPin() {
    final value = _lastPin;
    _lastPin = null;
    return value;
  }
}

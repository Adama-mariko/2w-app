import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/network_error.dart';
import '../../../core/utils/phone_utils.dart';
import '../models/login_result.dart';
import '../repositories/auth_repository.dart';

/// Écran « Bon retour » : numéro + PIN.
class LoginViewModel extends BaseViewModel {
  LoginViewModel({required this.repository});

  final AuthRepository repository;

  String _phone = '';
  String _pin = '';
  NetworkError? _error;
  LoginResult? _result;
  String? _lastPin;

  String get phone => _phone;
  String get pin => _pin;
  NetworkError? get error => _error;
  LoginResult? get result => _result;

  void setPhone(String value) {
    _phone = digitsOnly(value);
    _error = null;
    notifyListeners();
  }

  void addDigit(String digit) {
    if (isLoading || _pin.length >= AppConfig.pinLength) return;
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
    if (!isValidLocalPhone(_phone)) {
      _pin = '';
      _error = const NetworkError(
        id: 'invalid_phone',
        message: 'Saisissez votre numéro à 8 chiffres.',
      );
      notifyListeners();
      return;
    }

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

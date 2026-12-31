import 'package:dartz/dartz.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/network_error.dart';

/// Saisie du PIN en deux temps (« Saisir » puis « Confirmer »).
/// Sert à la création du PIN et au nouveau PIN après une réinitialisation.
class PinSetupViewModel extends BaseViewModel {
  PinSetupViewModel({required this.submit});

  /// Envoie le PIN confirmé à l'API.
  final Future<Either<NetworkError, Unit>> Function(String pin) submit;

  String _entry = '';
  String? _first;
  bool _mismatch = false;
  NetworkError? _error;

  String get entry => _entry;
  bool get isConfirming => _first != null;

  /// Vrai quand la confirmation ne correspondait pas à la première saisie.
  bool get mismatch => _mismatch;
  NetworkError? get error => _error;

  void addDigit(String digit) {
    if (isLoading || _entry.length >= AppConfig.pinLength) return;
    _mismatch = false;
    _error = null;
    _entry += digit;
    notifyListeners();
    if (_entry.length == AppConfig.pinLength) _complete();
  }

  void deleteDigit() {
    if (isLoading || _entry.isEmpty) return;
    _entry = _entry.substring(0, _entry.length - 1);
    notifyListeners();
  }

  Future<void> _complete() async {
    final first = _first;
    if (first == null) {
      _first = _entry;
      _entry = '';
      notifyListeners();
      return;
    }

    if (_entry != first) {
      _first = null;
      _entry = '';
      _mismatch = true;
      notifyListeners();
      return;
    }

    setLoading(true);
    final result = await submit(first);
    setLoading(false);
    result.fold((error) {
      _error = error;
      _first = null;
      _entry = '';
      notifyListeners();
      emit(RessourceViewModelEventType.error, error);
    }, (_) => emit(RessourceViewModelEventType.success));
  }
}

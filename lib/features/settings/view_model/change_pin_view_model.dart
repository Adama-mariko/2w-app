import 'package:dartz/dartz.dart';

import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/network_error.dart';

enum ChangePinStep { current, choose, confirm }

/// « Changer mon code PIN » : le PIN actuel, le nouveau, puis sa confirmation.
/// Le serveur reste seul juge du PIN actuel (3 erreurs bloquent le compte 15 minutes).
class ChangePinViewModel extends BaseViewModel {
  ChangePinViewModel({required this.submit});

  /// Envoie l'ancien et le nouveau PIN à l'API.
  final Future<Either<NetworkError, Unit>> Function(
    String currentPin,
    String newPin,
  )
  submit;

  ChangePinStep _step = ChangePinStep.current;
  String _entry = '';
  String _current = '';
  String _new = '';
  String? _message;
  bool _done = false;

  ChangePinStep get step => _step;
  String get entry => _entry;

  /// Le message d'erreur à montrer sous les pastilles (PIN différents, PIN refusé…).
  String? get message => _message;
  bool get isDone => _done;

  void addDigit(String digit) {
    if (isLoading || _done || _entry.length >= AppConfig.pinLength) return;
    _message = null;
    _entry += digit;
    notifyListeners();
    if (_entry.length == AppConfig.pinLength) _complete();
  }

  void deleteDigit() {
    if (isLoading || _done || _entry.isEmpty) return;
    _entry = _entry.substring(0, _entry.length - 1);
    notifyListeners();
  }

  Future<void> _complete() async {
    switch (_step) {
      case ChangePinStep.current:
        _current = _entry;
        _entry = '';
        _step = ChangePinStep.choose;
        notifyListeners();
      case ChangePinStep.choose:
        if (_entry == _current) {
          _entry = '';
          _message = 'Le nouveau PIN doit être différent de l\'actuel.';
          notifyListeners();
          return;
        }
        _new = _entry;
        _entry = '';
        _step = ChangePinStep.confirm;
        notifyListeners();
      case ChangePinStep.confirm:
        if (_entry != _new) {
          _entry = '';
          _new = '';
          _step = ChangePinStep.choose;
          _message = 'Les deux PIN sont différents. Recommencez.';
          notifyListeners();
          return;
        }
        await _send();
    }
  }

  Future<void> _send() async {
    setLoading(true);
    final result = await submit(_current, _new);
    setLoading(false);
    result.fold(
      (error) {
        _entry = '';
        _new = '';
        _message = error.message;
        // Un PIN actuel refusé : on le redemande. Toute autre erreur : on garde l'actuel.
        const wrongCurrent = {
          'pin_incorrect',
          'account_locked',
          'account_blocked',
        };
        if (wrongCurrent.contains(error.id)) {
          _current = '';
          _step = ChangePinStep.current;
        } else {
          _step = ChangePinStep.choose;
        }
        notifyListeners();
      },
      (_) {
        _done = true;
        _entry = '';
        notifyListeners();
        emit(RessourceViewModelEventType.success);
      },
    );
  }
}

import 'package:flutter/foundation.dart';

import '../../network/network_error.dart';

enum RessourceViewModelEventType { success, error }

typedef ViewModelEventCallback =
    void Function(RessourceViewModelEventType type, NetworkError? error);

/// Base des ViewModels : un état de chargement et un callback pour prévenir la vue
/// (message, navigation) sans qu'elle connaisse le dépôt.
abstract class BaseViewModel extends ChangeNotifier {
  ViewModelEventCallback? onEvent;

  bool _loading = false;
  bool _disposed = false;

  bool get isLoading => _loading;

  @protected
  void setLoading(bool value) {
    if (_loading == value) return;
    _loading = value;
    notifyListeners();
  }

  @protected
  void emit(RessourceViewModelEventType type, [NetworkError? error]) =>
      onEvent?.call(type, error);

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

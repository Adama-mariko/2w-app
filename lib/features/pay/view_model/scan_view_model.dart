import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../models/merchant_code.dart';
import '../models/merchant_preview.dart';
import '../repositories/pay_repository.dart';

/// Écran 10 : le client scanne le QR code du marchand.
class ScanViewModel extends BaseViewModel {
  ScanViewModel({required this.repository});

  final PayRepository repository;

  MerchantPreview? _preview;
  bool _busy = false;

  /// La boutique trouvée par le dernier scan réussi.
  MerchantPreview? get preview => _preview;

  /// Vrai pendant la vérification : les détections suivantes sont ignorées
  /// (la caméra lit le même QR code plusieurs fois par seconde).
  bool get isBusy => _busy;

  /// Le contenu d'un QR code vient d'être lu.
  Future<void> handle(String content) async {
    if (_busy) return;
    final code = merchantCodeFromQr(content);
    if (code == null) {
      _busy = true;
      emit(
        RessourceViewModelEventType.error,
        const NetworkError(
          id: 'invalid_qr',
          message: 'Ce QR code n\'est pas un QR code 2W.',
        ),
      );
      return;
    }

    _busy = true;
    notifyListeners();
    final result = await repository.lookupMerchant(code);
    result.fold((failure) => emit(RessourceViewModelEventType.error, failure), (
      merchant,
    ) {
      _preview = merchant;
      emit(RessourceViewModelEventType.success);
    });
  }

  /// La vue a fini de réagir (message affiché, écran fermé) : on peut scanner à nouveau.
  void resume() {
    _busy = false;
    notifyListeners();
  }
}

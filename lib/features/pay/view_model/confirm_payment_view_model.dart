import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/config/app_config.dart';
import '../../../core/utils/idempotency_key.dart';
import '../models/payment_draft.dart';
import '../models/payment_receipt.dart';
import '../repositories/pay_repository.dart';

/// Écran 13 : récapitulatif puis validation par le PIN.
/// Le paiement part dès le 4e chiffre et ne peut partir qu'une fois à la fois.
class ConfirmPaymentViewModel extends BaseViewModel {
  ConfirmPaymentViewModel({
    required this.repository,
    required this.draft,
    String Function()? keyFactory,
  }) : idempotencyKey = (keyFactory ?? newIdempotencyKey)();

  final PayRepository repository;
  final PaymentDraft draft;

  /// Une clé par écran de confirmation : rejouer cette demande ne débite pas deux fois.
  final String idempotencyKey;

  String _pin = '';
  bool _paying = false;
  PaymentReceipt? _receipt;

  String get pin => _pin;
  bool get isPaying => _paying;
  PaymentReceipt? get receipt => _receipt;

  /// Solde estimé après paiement, pour l'affichage. Le serveur reste seul juge.
  int? get balanceAfter {
    final balance = draft.balance;
    return balance == null ? null : balance - draft.amount;
  }

  void addDigit(String digit) {
    if (_paying || _pin.length >= AppConfig.pinLength) return;
    _pin += digit;
    notifyListeners();
    if (_pin.length == AppConfig.pinLength) _pay();
  }

  void delete() {
    if (_paying || _pin.isEmpty) return;
    _pin = _pin.substring(0, _pin.length - 1);
    notifyListeners();
  }

  Future<void> _pay() async {
    if (_paying) return;
    _paying = true;
    notifyListeners();

    final result = await repository.pay(
      merchantCode: draft.merchant.merchantCode,
      amount: draft.amount,
      pin: _pin,
      idempotencyKey: idempotencyKey,
    );

    // Le PIN ne reste jamais en mémoire une fois utilisé.
    _pin = '';
    _paying = false;
    await result.fold(
      (failure) async {
        notifyListeners();
        emit(RessourceViewModelEventType.error, failure);
      },
      (receipt) async {
        _receipt = receipt;
        await repository.rememberMerchant(draft.merchant);
        notifyListeners();
        emit(RessourceViewModelEventType.success);
      },
    );
  }
}

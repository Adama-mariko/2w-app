import '../../../core/common/view_models/base_view_model.dart';
import '../../home/models/merchant_info.dart';
import '../../home/repositories/home_repository.dart';
import '../services/qr_sharer.dart';

/// Ce que l'écran « Mon QR code » peut montrer.
enum MerchantQrState {
  loading,

  /// Pas de demande marchand : pas de QR code.
  notMerchant,
  pending,
  rejected,
  suspended,
  validated,
}

/// Écran 24 : le QR code du marchand. Seul un marchand **validé** a un QR code.
class MerchantQrViewModel extends BaseViewModel {
  MerchantQrViewModel({required this.home, required this.sharer});

  final HomeRepository home;
  final QrSharer sharer;

  MerchantInfo? _merchant;
  bool _loaded = false;
  bool _busy = false;
  String? _error;

  MerchantInfo? get merchant => _merchant;
  bool get isBusy => _busy;
  String? get error => _error;

  MerchantQrState get state {
    if (!_loaded) return MerchantQrState.loading;
    final info = _merchant;
    if (info == null) return MerchantQrState.notMerchant;
    return switch (info.status) {
      MerchantStatus.pending => MerchantQrState.pending,
      MerchantStatus.rejected => MerchantQrState.rejected,
      MerchantStatus.suspended => MerchantQrState.suspended,
      MerchantStatus.validated =>
        // Un marchand « validé » sans ID n'est pas censé exister : pas de QR vide.
        (info.merchantCode ?? '').isEmpty
            ? MerchantQrState.pending
            : MerchantQrState.validated,
    };
  }

  /// Le contenu du QR code : l'ID marchand.
  String get code => _merchant?.merchantCode ?? '';
  String get shopName => _merchant?.shopName ?? '';

  Future<void> load() async {
    final result = await home.loadMerchant();
    result.fold((_) {}, (info) => _merchant = info);
    _loaded = true;
    notifyListeners();
  }

  Future<void> share() => _run(
    () => sharer.share(merchantCode: code, shopName: shopName),
    'Le partage n\'a pas pu démarrer.',
  );

  Future<void> printOrSave() => _run(
    () => sharer.printOrSave(merchantCode: code, shopName: shopName),
    'Le document n\'a pas pu être créé.',
  );

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy || state != MerchantQrState.validated) return;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      await action();
    } catch (_) {
      _error = failure;
    }
    _busy = false;
    notifyListeners();
  }
}

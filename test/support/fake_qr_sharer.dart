import 'package:two_w/features/merchant/services/qr_sharer.dart';

/// Partage de test : il garde ce qu'on lui demande.
class FakeQrSharer implements QrSharer {
  final List<(String, String)> shared = [];
  final List<(String, String)> printed = [];
  Object? failure;

  @override
  Future<void> share({
    required String merchantCode,
    required String shopName,
  }) async {
    if (failure != null) throw failure!;
    shared.add((merchantCode, shopName));
  }

  @override
  Future<void> printOrSave({
    required String merchantCode,
    required String shopName,
  }) async {
    if (failure != null) throw failure!;
    printed.add((merchantCode, shopName));
  }
}

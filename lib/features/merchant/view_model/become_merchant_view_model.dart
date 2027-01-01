import 'dart:typed_data';

import '../../../core/camera/capture_guide.dart';
import '../../../core/common/view_models/base_view_model.dart';
import '../../../core/network/network_error.dart';
import '../../../core/services/photo_service.dart';
import '../repositories/merchant_repository.dart';

/// Les trois pièces demandées.
enum MerchantPiece {
  idFront(CaptureGuide.idFront),
  idBack(CaptureGuide.idBack),
  photo(CaptureGuide.selfie);

  const MerchantPiece(this.guide);

  /// Cadre de visée et caméra (arrière pour les CNI, avant pour le selfie).
  final CaptureGuide guide;
}

/// Écran 20 : formulaire « Devenir marchand ».
class BecomeMerchantViewModel extends BaseViewModel {
  BecomeMerchantViewModel({required this.repository, required this.photos});

  final MerchantRepository repository;
  final PhotoService photos;

  String _shopName = '';
  String _location = '';
  final Map<MerchantPiece, Uint8List> _pieces = {};
  bool _submitting = false;
  String? _error;

  String get shopName => _shopName;
  String get location => _location;
  String? get error => _error;
  bool get isSubmitting => _submitting;

  bool has(MerchantPiece piece) => _pieces.containsKey(piece);
  Uint8List? bytesOf(MerchantPiece piece) => _pieces[piece];

  /// Mêmes bornes que l'API (2 à 80 et 2 à 120 caractères) : elle reste seule juge.
  bool get canSubmit =>
      !_submitting &&
      _shopName.trim().length >= 2 &&
      _location.trim().length >= 2 &&
      MerchantPiece.values.every(has);

  void setShopName(String value) {
    _shopName = value;
    _error = null;
    notifyListeners();
  }

  void setLocation(String value) {
    _location = value;
    _error = null;
    notifyListeners();
  }

  /// Ouvre la caméra avec le cadre de la pièce. Fermer la caméra ne change rien.
  Future<void> pick(MerchantPiece piece) async {
    try {
      final bytes = await photos.capture(piece.guide);
      if (bytes == null) return;
      _pieces[piece] = bytes;
      _error = null;
    } catch (_) {
      _error = 'Cette photo ne peut pas être lue. Reprenez-la.';
    }
    notifyListeners();
  }

  /// Un seul envoi à la fois : un second appui est ignoré.
  Future<void> submit() async {
    if (!canSubmit) return;
    _submitting = true;
    _error = null;
    notifyListeners();

    final result = await repository.submit(
      shopName: _shopName.trim(),
      location: _location.trim(),
      documents: MerchantDocuments(
        idFront: _pieces[MerchantPiece.idFront]!,
        idBack: _pieces[MerchantPiece.idBack]!,
        photo: _pieces[MerchantPiece.photo]!,
      ),
    );

    _submitting = false;
    result.fold(
      (NetworkError failure) {
        _error = failure.message;
        notifyListeners();
        emit(RessourceViewModelEventType.error, failure);
      },
      (_) {
        notifyListeners();
        emit(RessourceViewModelEventType.success);
      },
    );
  }
}

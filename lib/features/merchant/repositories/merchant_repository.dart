import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';

/// Les trois pièces d'une demande marchand, déjà en JPEG.
class MerchantDocuments {
  const MerchantDocuments({
    required this.idFront,
    required this.idBack,
    required this.photo,
  });

  final Uint8List idFront;
  final Uint8List idBack;
  final Uint8List photo;
}

abstract class MerchantRepository {
  /// Envoie les trois photos puis enregistre la demande. L'équipe 2W la validera ensuite.
  Future<Either<NetworkError, Unit>> submit({
    required String shopName,
    required String location,
    required MerchantDocuments documents,
  });
}

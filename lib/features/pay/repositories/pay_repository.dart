import 'package:dartz/dartz.dart';

import '../../../core/network/network_error.dart';
import '../models/merchant_preview.dart';
import '../models/payment_receipt.dart';

abstract class PayRepository {
  /// La boutique qui correspond à [merchantCode] (ID normalisé). Erreur `merchant_not_found`
  /// si l'ID est inconnu, non validé, suspendu ou bloqué.
  Future<Either<NetworkError, MerchantPreview>> lookupMerchant(
    String merchantCode,
  );

  /// Paie un marchand. [idempotencyKey] identifie cette tentative : la rejouer ne débite pas
  /// deux fois.
  Future<Either<NetworkError, PaymentReceipt>> pay({
    required String merchantCode,
    required int amount,
    required String pin,
    required String idempotencyKey,
  });

  /// Les marchands payés récemment, du plus récent au plus ancien (lus dans le cache du téléphone).
  List<MerchantPreview> recentMerchants();

  Future<void> rememberMerchant(MerchantPreview merchant);
}

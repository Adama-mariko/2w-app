import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/pay/models/merchant_preview.dart';
import 'package:two_w/features/pay/models/payment_receipt.dart';
import 'package:two_w/features/pay/repositories/pay_repository.dart';

const MerchantPreview boutiqueAma = MerchantPreview(
  merchantCode: '2W-WW001',
  shopName: 'Boutique Ama',
  location: 'Grand Marché',
);

final PaymentReceipt testReceipt = PaymentReceipt(
  transactionId: 'u1_key',
  reference: 'TX8F3A21',
  amount: 5000,
  payerName: 'Kofi Mensah',
  merchantName: 'Boutique Ama',
  merchantCode: '2W-WW001',
  newBalance: 15000,
  createdAt: DateTime.utc(2026, 12, 21, 10, 42),
);

/// Dépôt de paiement de test : on règle les réponses, il garde les appels reçus.
class FakePayRepository implements PayRepository {
  Either<NetworkError, MerchantPreview> lookupResponse = const Right(
    boutiqueAma,
  );
  Either<NetworkError, PaymentReceipt>? payResponse;
  List<MerchantPreview> recents = [];

  final List<String> lookups = [];
  final List<Map<String, Object>> payCalls = [];
  final List<MerchantPreview> remembered = [];

  /// Si renseigné, le paiement attend ce Future (pour tester « en cours »).
  Future<void>? payGate;

  @override
  Future<Either<NetworkError, MerchantPreview>> lookupMerchant(
    String merchantCode,
  ) async {
    lookups.add(merchantCode);
    return lookupResponse;
  }

  @override
  Future<Either<NetworkError, PaymentReceipt>> pay({
    required String merchantCode,
    required int amount,
    required String pin,
    required String idempotencyKey,
  }) async {
    payCalls.add({
      'merchantCode': merchantCode,
      'amount': amount,
      'pin': pin,
      'idempotencyKey': idempotencyKey,
    });
    await payGate;
    return payResponse ?? Right(testReceipt);
  }

  @override
  List<MerchantPreview> recentMerchants() => recents;

  @override
  Future<void> rememberMerchant(MerchantPreview merchant) async =>
      remembered.add(merchant);
}

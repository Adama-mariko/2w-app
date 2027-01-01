import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/hive/local_cache.dart';
import '../../../core/network/functions_client.dart';
import '../../../core/network/network_error.dart';
import '../models/merchant_preview.dart';
import '../models/payment_receipt.dart';
import 'pay_repository.dart';

class PayRepositoryImpl implements PayRepository {
  PayRepositoryImpl({
    required this.functions,
    required this.auth,
    required this.cache,
  });

  final FunctionsClient functions;
  final FirebaseAuth auth;
  final LocalCache cache;

  static const String recentsKey = 'recent_merchants';
  static const int maxRecents = 5;

  String? get _uid => auth.currentUser?.uid;

  @override
  Future<Either<NetworkError, MerchantPreview>> lookupMerchant(
    String merchantCode,
  ) async {
    final result = await functions.call('lookupMerchant', {
      'merchantCode': merchantCode,
    });
    return result.map(MerchantPreview.fromMap);
  }

  @override
  Future<Either<NetworkError, PaymentReceipt>> pay({
    required String merchantCode,
    required int amount,
    required String pin,
    required String idempotencyKey,
  }) async {
    final result = await functions.call('pay', {
      'merchantCode': merchantCode,
      'amount': amount,
      'pin': pin,
      'idempotencyKey': idempotencyKey,
    });
    return result.map(PaymentReceipt.fromMap);
  }

  @override
  List<MerchantPreview> recentMerchants() {
    final uid = _uid;
    if (uid == null) return const [];
    final cached = cache.getMapList(uid, recentsKey);
    if (cached == null) return const [];
    return cached.data.map(MerchantPreview.fromMap).toList();
  }

  @override
  Future<void> rememberMerchant(MerchantPreview merchant) async {
    final uid = _uid;
    if (uid == null) return;
    final others = recentMerchants().where(
      (m) => m.merchantCode != merchant.merchantCode,
    );
    final updated = [merchant, ...others].take(maxRecents);
    await cache.putJson(uid, recentsKey, [for (final m in updated) m.toJson()]);
  }
}

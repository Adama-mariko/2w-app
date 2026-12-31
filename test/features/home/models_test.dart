import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/features/home/models/merchant_info.dart';
import 'package:two_w/features/home/models/transaction_item.dart';

Map<String, dynamic> payment({
  String payer = 'client1',
  String merchant = 'shop1',
  int amount = 2500,
}) => {
  'type': 'qr_payment',
  'status': 'success',
  'amount': amount,
  'payerUid': payer,
  'payerName': 'Kofi Mensah',
  'merchantUid': merchant,
  'merchantName': 'Chez Mama Afi',
  'merchantCode': '2W-WW001',
  'reference': '2W-REF-1',
  'participants': [payer, merchant],
  'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 30, 10, 42)),
};

void main() {
  group('TransactionItem', () {
    test('le client voit un débit vers le marchand', () {
      final item = TransactionItem.fromFirestore(
        't1',
        payment(),
        uid: 'client1',
      )!;

      expect(item.direction, TransactionDirection.debit);
      expect(item.title, 'Chez Mama Afi');
      expect(item.label, 'Paiement QR');
      expect(item.amount, 2500);
      expect(item.isCredit, isFalse);
    });

    test('le marchand voit un crédit du client', () {
      final item = TransactionItem.fromFirestore(
        't1',
        payment(),
        uid: 'shop1',
      )!;

      expect(item.direction, TransactionDirection.credit);
      expect(item.title, 'Kofi Mensah');
      expect(item.label, 'Paiement reçu');
    });

    test('une recharge est un crédit de World-Wallet', () {
      final item = TransactionItem.fromFirestore('t2', {
        'type': 'topup',
        'status': 'success',
        'amount': 10000,
        'recipientUid': 'client1',
        'reference': 'TOPUP-1',
        'createdAt': Timestamp.fromDate(DateTime.utc(2026, 12, 29)),
      }, uid: 'client1')!;

      expect(item.kind, TransactionKind.topUp);
      expect(item.isCredit, isTrue);
      expect(item.title, 'World-Wallet');
      expect(item.label, 'Recharge');
    });

    test('ignore ce qui ne concerne pas l\'utilisateur ou est incomplet', () {
      expect(
        TransactionItem.fromFirestore('t', payment(), uid: 'autre'),
        isNull,
      );
      expect(
        TransactionItem.fromFirestore('t', {
          'type': 'qr_payment',
        }, uid: 'client1'),
        isNull,
      );
      expect(
        TransactionItem.fromFirestore('t', {
          ...payment(),
          'type': 'inconnu',
        }, uid: 'client1'),
        isNull,
      );
    });

    test('le cache JSON redonne la même ligne', () {
      final item = TransactionItem.fromFirestore(
        't1',
        payment(),
        uid: 'client1',
      )!;
      expect(TransactionItem.fromJson(item.toJson()), item);
    });
  });

  group('MerchantInfo', () {
    test('lit les 4 statuts', () {
      for (final status in MerchantStatus.values) {
        final info = MerchantInfo.fromMap({
          'status': status.name,
          'shopName': 'Boutique Ama',
        });
        expect(info?.status, status);
      }
    });

    test('statut inconnu ou absent : pas de demande', () {
      expect(MerchantInfo.fromMap({'status': 'zzz'}), isNull);
      expect(MerchantInfo.fromMap({}), isNull);
    });

    test('validé : code marchand ; en attente : pas de code', () {
      final validated = MerchantInfo.fromMap({
        'status': 'validated',
        'shopName': 'Boutique Ama',
        'merchantCode': '2W-WW001',
      })!;
      expect(validated.isValidated, isTrue);
      expect(validated.merchantCode, '2W-WW001');
      expect(MerchantInfo.fromMap(validated.toJson()), validated);

      final pending = MerchantInfo.fromMap({
        'status': 'pending',
        'shopName': 'Boutique Ama',
      })!;
      expect(pending.isPending, isTrue);
      expect(pending.merchantCode, isNull);
    });
  });
}

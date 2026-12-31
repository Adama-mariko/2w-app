import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/features/auth/models/user_profile.dart';

void main() {
  test('lit un document Firestore', () {
    final profile = UserProfile.fromFirestore('u1', {
      'name': 'Kofi Mensah',
      'phone': '+22890123456',
      'userCode': '2W-US001',
      'balance': 2500,
      'blocked': true,
      'mustChangePin': true,
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
    });

    expect(profile.uid, 'u1');
    expect(profile.balance, 2500);
    expect(profile.blocked, isTrue);
    expect(profile.mustChangePin, isTrue);
    expect(profile.createdAt, DateTime.utc(2026, 1, 2));
  });

  test('valeurs par défaut quand des champs manquent', () {
    final profile = UserProfile.fromFirestore('u1', {});
    expect(profile.name, '');
    expect(profile.balance, 0);
    expect(profile.blocked, isFalse);
    expect(profile.createdAt, isNull);
  });

  test('le cache JSON redonne le même profil', () {
    final profile = UserProfile.fromFirestore('u1', {
      'name': 'Kofi',
      'phone': '+22890123456',
      'userCode': '2W-US001',
      'balance': 100,
      'createdAt': Timestamp.fromDate(DateTime.utc(2026, 1, 2)),
    });

    expect(UserProfile.fromJson(profile.toJson()), profile);
  });
}

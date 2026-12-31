import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

/// Le compte de l'utilisateur, tel que `2w-api` l'enregistre dans `users/{uid}`.
class UserProfile extends Equatable {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.phone,
    required this.userCode,
    required this.balance,
    this.blocked = false,
    this.mustChangePin = false,
    this.photoPath,
    this.createdAt,
  });

  final String uid;
  final String name;

  /// Format international : +22890123456.
  final String phone;

  /// ID utilisateur, par exemple 2W-US001.
  final String userCode;

  /// Solde en FCFA. Il vient toujours du serveur : l'app ne le calcule jamais.
  final int balance;
  final bool blocked;
  final bool mustChangePin;
  final String? photoPath;
  final DateTime? createdAt;

  factory UserProfile.fromFirestore(String uid, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return UserProfile(
      uid: uid,
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      userCode: data['userCode'] as String? ?? '',
      balance: (data['balance'] as num?)?.toInt() ?? 0,
      blocked: data['blocked'] as bool? ?? false,
      mustChangePin: data['mustChangePin'] as bool? ?? false,
      photoPath: data['photoPath'] as String?,
      createdAt: created is Timestamp ? created.toDate().toUtc() : null,
    );
  }

  /// Lecture depuis le cache local (JSON).
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt'] as String?;
    return UserProfile(
      uid: json['uid'] as String? ?? '',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      userCode: json['userCode'] as String? ?? '',
      balance: (json['balance'] as num?)?.toInt() ?? 0,
      blocked: json['blocked'] as bool? ?? false,
      mustChangePin: json['mustChangePin'] as bool? ?? false,
      photoPath: json['photoPath'] as String?,
      createdAt: created == null ? null : DateTime.tryParse(created)?.toUtc(),
    );
  }

  Map<String, dynamic> toJson() => {
    'uid': uid,
    'name': name,
    'phone': phone,
    'userCode': userCode,
    'balance': balance,
    'blocked': blocked,
    'mustChangePin': mustChangePin,
    'photoPath': photoPath,
    'createdAt': createdAt?.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [
    uid,
    name,
    phone,
    userCode,
    balance,
    blocked,
    mustChangePin,
    photoPath,
    createdAt,
  ];
}

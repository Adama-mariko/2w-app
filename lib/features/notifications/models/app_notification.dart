import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:equatable/equatable.dart';

enum NotificationKind {
  cashReceived,
  topUp,
  merchantValidated,
  merchantRejected,
  other;

  static NotificationKind fromApi(String? value) => switch (value) {
    'cash_received' => NotificationKind.cashReceived,
    'topup' => NotificationKind.topUp,
    'merchant_validated' => NotificationKind.merchantValidated,
    'merchant_rejected' => NotificationKind.merchantRejected,
    _ => NotificationKind.other,
  };
}

/// Une alerte de l'utilisateur : « Cash reçu + 5 000 FCFA », « Compte marchand activé »…
/// Le titre et le texte viennent de l'API, déjà en français.
class AppNotification extends Equatable {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.read,
    required this.createdAt,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final bool read;
  final DateTime createdAt;

  AppNotification asRead() => AppNotification(
    id: id,
    kind: kind,
    title: title,
    body: body,
    read: true,
    createdAt: createdAt,
  );

  /// `null` quand le document est incomplet : on l'ignore.
  static AppNotification? fromFirestore(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    final title = data['title'];
    if (created is! Timestamp || title is! String) return null;
    return AppNotification(
      id: id,
      kind: NotificationKind.fromApi(data['type'] as String?),
      title: title,
      body: data['body'] as String? ?? '',
      read: data['read'] == true,
      createdAt: created.toDate().toUtc(),
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String? ?? '',
        kind: NotificationKind.values.firstWhere(
          (k) => k.name == json['kind'],
          orElse: () => NotificationKind.other,
        ),
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        read: json['read'] == true,
        createdAt:
            DateTime.tryParse(json['createdAt'] as String? ?? '')?.toUtc() ??
            DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'body': body,
    'read': read,
    'createdAt': createdAt.toUtc().toIso8601String(),
  };

  @override
  List<Object?> get props => [id, kind, title, body, read, createdAt];
}

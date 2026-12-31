import 'package:equatable/equatable.dart';

/// État de la demande marchand, tel que l'admin le fait évoluer.
enum MerchantStatus {
  pending,
  validated,
  rejected,
  suspended;

  static MerchantStatus? parse(Object? value) {
    for (final status in MerchantStatus.values) {
      if (status.name == value) return status;
    }
    return null;
  }
}

/// Le compte marchand de l'utilisateur (`merchants/{uid}`), s'il en a fait la demande.
class MerchantInfo extends Equatable {
  const MerchantInfo({
    required this.status,
    required this.shopName,
    this.location = '',
    this.merchantCode,
    this.rejectionReason,
  });

  final MerchantStatus status;
  final String shopName;
  final String location;

  /// Identifiant public, par exemple 2W-WW001. Absent tant que la demande n'est pas validée.
  final String? merchantCode;
  final String? rejectionReason;

  bool get isValidated => status == MerchantStatus.validated;
  bool get isPending => status == MerchantStatus.pending;

  /// `null` quand le document n'a pas de statut connu : on le traite comme « pas de demande ».
  static MerchantInfo? fromMap(Map<String, dynamic> data) {
    final status = MerchantStatus.parse(data['status']);
    if (status == null) return null;
    return MerchantInfo(
      status: status,
      shopName: data['shopName'] as String? ?? '',
      location: data['location'] as String? ?? '',
      merchantCode: data['merchantCode'] as String?,
      rejectionReason: data['rejectionReason'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'shopName': shopName,
    'location': location,
    'merchantCode': merchantCode,
    'rejectionReason': rejectionReason,
  };

  @override
  List<Object?> get props => [
    status,
    shopName,
    location,
    merchantCode,
    rejectionReason,
  ];
}

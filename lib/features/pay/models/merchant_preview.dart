import 'package:equatable/equatable.dart';
import 'package:flutter/widgets.dart';

/// La boutique qui correspond à un ID, montrée au client avant qu'il paie.
class MerchantPreview extends Equatable {
  const MerchantPreview({
    required this.merchantCode,
    required this.shopName,
    this.location = '',
  });

  final String merchantCode;
  final String shopName;
  final String location;

  factory MerchantPreview.fromMap(Map<String, dynamic> data) => MerchantPreview(
    merchantCode: data['merchantCode'] as String? ?? '',
    shopName: data['shopName'] as String? ?? '',
    location: data['location'] as String? ?? '',
  );

  Map<String, dynamic> toJson() => {
    'merchantCode': merchantCode,
    'shopName': shopName,
    'location': location,
  };

  /// « Boutique Ama » devient « BA ».
  String get initials {
    final parts = shopName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
    final result = letters.join();
    return result.isEmpty ? '2W' : result;
  }

  @override
  List<Object?> get props => [merchantCode, shopName, location];
}

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Pastille orange avec les initiales de la boutique.
class MerchantAvatar extends StatelessWidget {
  const MerchantAvatar({required this.initials, this.radius = 22, super.key});

  final String initials;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        initials,
        style: TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.7,
        ),
      ),
    );
  }
}

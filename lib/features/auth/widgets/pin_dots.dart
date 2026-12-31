import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../core/theme/app_colors.dart';

/// Les 4 pastilles du PIN : pleines au fur et à mesure de la saisie.
class PinDots extends StatelessWidget {
  const PinDots({required this.filled, this.hasError = false, super.key});

  final int filled;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$filled chiffres saisis sur ${AppConfig.pinLength}',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(AppConfig.pinLength, (index) {
          final isFilled = index < filled;
          return Container(
            key: ValueKey('pin_dot_$index'),
            width: 16,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 9),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? AppColors.primary : Colors.transparent,
              border: Border.all(
                color: hasError ? AppColors.debit : AppColors.primary,
                width: 1.5,
              ),
            ),
          );
        }),
      ),
    );
  }
}

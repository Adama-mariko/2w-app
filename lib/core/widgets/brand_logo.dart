import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Logo 2W : carré noir arrondi, « 2W » orange en gras (maquette).
class BrandLogo extends StatelessWidget {
  const BrandLogo({this.size = 44, this.bordered = false, super.key});

  final double size;

  /// Liseré orange autour du carré (écran de démarrage).
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '2W',
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(size * 0.27),
          border: bordered
              ? Border.all(color: AppColors.primary, width: size * 0.035)
              : null,
        ),
        child: FittedBox(
          child: Padding(
            padding: EdgeInsets.all(size * 0.16),
            child: Text(
              '2W',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: size * 0.42,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

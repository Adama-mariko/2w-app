import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Pastille d'état des écrans plein écran (succès, erreur, attente) : disque plein
/// entouré d'un halo clair, comme sur la maquette.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    required this.icon,
    this.color = AppColors.primary,
    this.outlined = false,
    super.key,
  });

  final IconData icon;
  final Color color;

  /// Disque blanc cerclé de la couleur (écran « en attente ») au lieu du disque plein.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 116,
      height: 116,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: 0.14),
      ),
      alignment: Alignment.center,
      child: Container(
        width: 92,
        height: 92,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: outlined ? Colors.white : color,
          border: outlined ? Border.all(color: color, width: 3) : null,
        ),
        child: Icon(icon, size: 48, color: outlined ? color : Colors.white),
      ),
    );
  }
}

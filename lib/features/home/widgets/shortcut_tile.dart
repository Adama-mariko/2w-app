import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Un raccourci de l'accueil (Payer, Saisie ID, Budget…). Avec [badge], la fonction n'existe
/// pas encore : la tuile reste visible, grisée, et ne fait rien.
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;

  bool get _available => badge == null;

  @override
  Widget build(BuildContext context) {
    final color = _available ? AppColors.ink : AppColors.textMuted;
    return Semantics(
      button: true,
      enabled: _available,
      label: _available ? label : '$label, $badge',
      excludeSemantics: true,
      child: InkWell(
        onTap: _available ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: _available ? AppColors.primarySoft : AppColors.border,
            borderRadius: BorderRadius.circular(16),
          ),
          // Réduit le contenu au besoin (texte agrandi dans les réglages Android)
          // au lieu de le laisser déborder de la tuile.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 28,
                  color: _available
                      ? AppColors.primaryDark
                      : AppColors.textMuted,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: color,
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    key: const ValueKey('unavailable_badge'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.textMuted,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

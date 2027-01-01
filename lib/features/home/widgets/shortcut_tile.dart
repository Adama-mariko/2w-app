import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Un raccourci de l'accueil (Payer, Saisie ID, Budget…) : un carré arrondi avec une icône
/// au trait, et son libellé dessous. Avec [badge], la fonction n'existe pas encore : la
/// tuile reste visible, grisée, et ne fait rien. Deux tons de la charte : [dark] carré noir
/// à icône orange (les deux paiements), sinon carré orange à icône blanche.
class ShortcutTile extends StatelessWidget {
  const ShortcutTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.badge,
    this.dark = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? badge;
  final bool dark;

  bool get _available => badge == null;

  @override
  Widget build(BuildContext context) {
    final Color box;
    final Color glyph;
    if (!_available) {
      box = AppColors.border;
      glyph = AppColors.textMuted;
    } else if (dark) {
      box = AppColors.ink;
      glyph = AppColors.primary;
    } else {
      box = AppColors.primary;
      glyph = Colors.white;
    }

    return Semantics(
      button: true,
      enabled: _available,
      label: _available ? label : '$label, $badge',
      excludeSemantics: true,
      child: InkWell(
        onTap: _available ? onTap : null,
        borderRadius: BorderRadius.circular(16),
        // Réduit le contenu au besoin (texte agrandi dans les réglages Android)
        // au lieu de le laisser déborder.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 92,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: box,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, size: 26, color: glyph),
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.2,
                    fontWeight: FontWeight.w600,
                    color: _available ? AppColors.ink : AppColors.textMuted,
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(height: 4),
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
                        fontSize: 10,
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

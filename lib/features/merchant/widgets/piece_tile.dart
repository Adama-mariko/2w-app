import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Une pièce à fournir (CNI recto, CNI verso, photo) : vignette, état, action.
class PieceTile extends StatelessWidget {
  const PieceTile({
    required this.icon,
    required this.label,
    required this.actionLabel,
    required this.bytes,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;

  /// « Ajouter » ou « Prendre une photo » tant que la pièce manque.
  final String actionLabel;
  final Uint8List? bytes;
  final VoidCallback onTap;

  bool get _added => bytes != null;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _added ? '$label, ajoutée' : '$label, $actionLabel',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _added ? AppColors.primarySoft : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _added ? AppColors.primaryBorder : AppColors.border,
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: _added
                      ? Image.memory(bytes!, fit: BoxFit.cover)
                      : ColoredBox(
                          color: AppColors.border,
                          child: Icon(icon, color: AppColors.textMuted),
                        ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                flex: 2,
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (_added)
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, size: 18, color: AppColors.credit),
                    SizedBox(width: 4),
                    Text(
                      'Ajoutée',
                      key: ValueKey('piece_added'),
                      style: TextStyle(
                        color: AppColors.credit,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                )
              else
                Flexible(
                  child: Text(
                    actionLabel,
                    textAlign: TextAlign.end,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

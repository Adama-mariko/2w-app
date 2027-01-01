import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Clavier numérique de la maquette : 1 à 9, 0 et effacer.
class PinPad extends StatelessWidget {
  const PinPad({
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    this.dark = false,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;

  /// Touches blanches pour le fond noir (validation du paiement, connexion).
  final bool dark;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫'],
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Row(
            children: [
              for (final key in row)
                Expanded(
                  child: _Key(label: key, dark: dark, onTap: () => _tap(key)),
                ),
            ],
          ),
      ],
    );
  }

  void _tap(String key) {
    if (!enabled || key.isEmpty) return;
    HapticFeedback.selectionClick();
    if (key == '⌫') {
      onDelete();
    } else {
      onDigit(key);
    }
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap, required this.dark});

  final String label;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final color = dark ? Colors.white : AppColors.ink;
    if (label.isEmpty) return const SizedBox(height: 64);

    final isDelete = label == '⌫';
    return Semantics(
      button: true,
      label: isDelete ? 'Effacer' : label,
      excludeSemantics: true,
      child: InkResponse(
        key: ValueKey('pin_key_$label'),
        onTap: onTap,
        radius: 36,
        child: SizedBox(
          height: 64,
          child: Center(
            child: isDelete
                ? Icon(Icons.backspace_outlined, color: color)
                : Text(
                    label,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

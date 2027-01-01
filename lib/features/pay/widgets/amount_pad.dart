import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Clavier du montant (maquette, écran 12) : 1 à 9, « 000 », 0 et effacer.
class AmountPad extends StatelessWidget {
  const AmountPad({
    required this.onDigit,
    required this.onThousands,
    required this.onDelete,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onThousands;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['000', '0', '⌫'],
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in rows)
          Row(
            children: [
              for (final key in row)
                Expanded(
                  child: _Key(label: key, onTap: () => _tap(key)),
                ),
            ],
          ),
      ],
    );
  }

  void _tap(String key) {
    HapticFeedback.selectionClick();
    switch (key) {
      case '⌫':
        onDelete();
      case '000':
        onThousands();
      default:
        onDigit(key);
    }
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDelete = label == '⌫';
    return Semantics(
      button: true,
      label: isDelete ? 'Effacer' : label,
      excludeSemantics: true,
      child: InkResponse(
        key: ValueKey('amount_key_$label'),
        onTap: onTap,
        radius: 36,
        child: SizedBox(
          height: 56,
          child: Center(
            child: isDelete
                ? const Icon(Icons.backspace_outlined, color: AppColors.ink)
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

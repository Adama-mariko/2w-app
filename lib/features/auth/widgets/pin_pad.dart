import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_colors.dart';

/// Clavier numérique de la maquette : 1 à 9, 0 et effacer.
class PinPad extends StatelessWidget {
  const PinPad({
    required this.onDigit,
    required this.onDelete,
    this.enabled = true,
    super.key,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final bool enabled;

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
                  child: _Key(label: key, onTap: () => _tap(key)),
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
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
                ? const Icon(Icons.backspace_outlined, color: AppColors.ink)
                : Text(
                    label,
                    style: const TextStyle(
                      fontSize: 28,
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

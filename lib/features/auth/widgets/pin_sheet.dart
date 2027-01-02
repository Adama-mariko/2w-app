import 'package:flutter/material.dart';

import 'pin_entry.dart';

/// Feuille noire aux coins arrondis du bas de l'écran : titre et pastilles (le clavier est celui du téléphone)
/// (validation du paiement, code PIN de connexion).
class PinSheet extends StatelessWidget {
  const PinSheet({
    required this.title,
    required this.filled,
    required this.onDigit,
    required this.onDelete,
    this.hasError = false,
    this.enabled = true,
    this.status,
    super.key,
  });

  final String title;
  final int filled;
  final bool hasError;
  final bool enabled;

  /// Indicateur d'attente ou message d'erreur affiché sous les pastilles.
  final Widget? status;
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      decoration: const BoxDecoration(
        color: Color(0xFF111111),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          PinEntry(
            filled: filled,
            hasError: hasError,
            enabled: enabled,
            onDigit: onDigit,
            onDelete: onDelete,
          ),
          SizedBox(height: 40, child: Center(child: status)),
        ],
      ),
    );
  }
}

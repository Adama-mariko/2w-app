import 'package:flutter/material.dart';

/// Couleurs de la maquette validée (orange, noir, blanc).
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFFFF6B00);
  static const Color primaryDark = Color(0xFFB34A00);
  static const Color primarySoft = Color(0xFFFFF1E6);
  static const Color primaryBorder = Color(0xFFFFC9A3);

  static const Color ink = Color(0xFF111111);
  static const Color textSecondary = Color(0xFF444444);
  static const Color textMuted = Color(0xFF999999);
  static const Color border = Color(0xFFEEEEEE);
  static const Color background = Color(0xFFFFFFFF);

  /// Crédits en vert, débits en rouge dans l'historique.
  static const Color credit = Color(0xFF1B9E5A);
  static const Color debit = Color(0xFFD93025);

  /// « Validation en cours » : bandeau jaune.
  static const Color pendingBackground = Color(0xFFFFF6D6);
  static const Color pendingBorder = Color(0xFFF2D36B);
  static const Color pendingText = Color(0xFF7A5A00);
}

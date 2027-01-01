import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/status_badge.dart';

/// Texte d'erreur sous un champ ou un clavier.
class AuthErrorText extends StatelessWidget {
  const AuthErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.debit, fontSize: 14),
      ),
    );
  }
}

/// Écran d'erreur plein écran (PIN incorrect, compte bloqué…) : icône, titre, texte, actions.
class AuthStatusScaffold extends StatelessWidget {
  const AuthStatusScaffold({
    required this.icon,
    required this.title,
    required this.children,
    required this.actions,
    this.iconColor = AppColors.debit,
    super.key,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final List<Widget> children;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.zero,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
            child: Column(
              children: [
                StatusBadge(icon: icon, color: iconColor),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 8),
                ...children,
                const SizedBox(height: 20),
                ...actions,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatusText extends StatelessWidget {
  const StatusText(this.text, {this.bold = false, super.key});

  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 16,
          height: 1.4,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          color: bold ? AppColors.ink : AppColors.textSecondary,
        ),
      ),
    );
  }
}

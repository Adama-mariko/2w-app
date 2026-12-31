import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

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
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: iconColor.withValues(alpha: 0.1),
                ),
                child: Icon(icon, size: 44, color: iconColor),
              ),
              const SizedBox(height: 24),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 12),
              ...children,
              const Spacer(),
              ...actions,
            ],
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

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../view_model/pin_setup_view_model.dart';
import 'auth_message.dart';
import 'pin_dots.dart';
import 'pin_pad.dart';

/// Corps commun de « Création du code PIN » et « Nouveau PIN » : deux étapes et le clavier.
class PinSetupBody extends StatelessWidget {
  const PinSetupBody({
    required this.viewModel,
    required this.title,
    required this.subtitle,
    this.banner,
    super.key,
  });

  final PinSetupViewModel viewModel;
  final String title;
  final String subtitle;
  final Widget? banner;

  @override
  Widget build(BuildContext context) {
    final confirming = viewModel.isConfirming;
    final error = viewModel.error;

    return SafeArea(
      // Défilable : sur un petit écran le clavier ne doit jamais être coupé.
      child: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: Column(
                children: [
                  if (banner != null) ...[banner!, const SizedBox(height: 16)],
                  _Steps(confirming: confirming),
                  const SizedBox(height: 24),
                  Text(
                    confirming ? 'Confirmez votre PIN' : title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    confirming ? 'Saisissez-le une seconde fois.' : subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.4,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  PinDots(
                    filled: viewModel.entry.length,
                    hasError: viewModel.mismatch || error != null,
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 40,
                    child: viewModel.isLoading
                        ? const Center(
                            child: SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                              ),
                            ),
                          )
                        : viewModel.mismatch
                        ? const AuthErrorText(
                            'Les deux PIN sont différents. Recommencez.',
                          )
                        : error != null
                        ? AuthErrorText(error.message)
                        : null,
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(28),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.08),
                          blurRadius: 16,
                          offset: const Offset(0, -4),
                        ),
                      ],
                    ),
                    child: PinPad(
                      enabled: !viewModel.isLoading,
                      onDigit: viewModel.addDigit,
                      onDelete: viewModel.deleteDigit,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.confirming});

  final bool confirming;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        _Step(label: '1. Saisir', active: !confirming),
        _Step(label: '2. Confirmer', active: confirming),
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: active ? AppColors.primary : const Color(0xFFF1F1F1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: active ? Colors.white : AppColors.textMuted,
        ),
      ),
    );
  }
}

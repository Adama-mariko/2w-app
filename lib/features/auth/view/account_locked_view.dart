import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/routes/navigation.dart';
import '../../../core/routes/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/auth_message.dart';

/// « 14:32 » : le temps restant, au format minutes:secondes.
String formatCountdown(Duration remaining) {
  final total = remaining.isNegative ? 0 : remaining.inSeconds;
  final minutes = (total ~/ 60).toString().padLeft(2, '0');
  final seconds = (total % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

/// Écran 30 : « Compte bloqué 15 minutes » avec compte à rebours.
class AccountLockedView extends StatefulWidget {
  const AccountLockedView({this.lockedUntilMs, this.now, super.key});

  /// Fin du blocage, en millisecondes depuis 1970 (renvoyée par l'API).
  final int? lockedUntilMs;

  /// Horloge injectable pour les tests.
  final DateTime Function()? now;

  @override
  State<AccountLockedView> createState() => _AccountLockedViewState();
}

class _AccountLockedViewState extends State<AccountLockedView> {
  Timer? _timer;
  late Duration _remaining;

  DateTime _now() => (widget.now ?? DateTime.now)();

  Duration _compute() {
    final until = widget.lockedUntilMs;
    if (until == null) return Duration.zero;
    return DateTime.fromMillisecondsSinceEpoch(until).difference(_now());
  }

  @override
  void initState() {
    super.initState();
    _remaining = _compute();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final next = _compute();
      if (!mounted) return;
      setState(() => _remaining = next);
      if (next <= Duration.zero) _timer?.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final over = _remaining <= Duration.zero;
    return AuthStatusScaffold(
      icon: Icons.timer_outlined,
      title: 'Compte bloqué 15 minutes',
      actions: [
        FilledButton(
          key: const ValueKey('understood'),
          onPressed: Get.back<void>,
          style: FilledButton.styleFrom(backgroundColor: AppColors.ink),
          child: Text(over ? 'Réessayer' : "J'ai compris"),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => replace(Routes.forgotPin),
          child: const Text(
            'PIN oublié ? Contacter World-Wallet',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
      children: [
        const StatusText('Vous avez saisi 3 fois un mauvais PIN.'),
        if (over)
          const StatusText('Vous pouvez réessayer maintenant.', bold: true)
        else ...[
          const StatusText('Réessayez dans'),
          Text(
            formatCountdown(_remaining),
            key: const ValueKey('countdown'),
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ],
    );
  }
}

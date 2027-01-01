import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_logo.dart';

/// « Kofi Mensah » devient « KM ».
String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
  final result = letters.join();
  return result.isEmpty ? '2W' : result;
}

/// En-tête de l'accueil, comme la maquette : « 2W » à gauche, puis la cloche des
/// notifications et la photo de l'utilisateur (ses initiales à défaut) à droite.
class HomeHeader extends StatelessWidget {
  const HomeHeader({
    required this.name,
    required this.unreadCount,
    required this.onNotifications,
    required this.onProfile,
    super.key,
  });

  final String name;
  final int unreadCount;
  final VoidCallback onNotifications;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const BrandLogo(size: 42),
        const Spacer(),
        _Bell(count: unreadCount, onTap: onNotifications),
        const SizedBox(width: 4),
        Semantics(
          button: true,
          label: 'Mon profil',
          child: InkWell(
            key: const ValueKey('home_avatar'),
            onTap: onProfile,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
              ),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: AppColors.primarySoft,
                child: Text(
                  initialsOf(name),
                  style: const TextStyle(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = count >= 10 ? '9+' : '$count';
    return Semantics(
      button: true,
      label: count == 0
          ? 'Notifications'
          : 'Notifications, $count non lue${count > 1 ? 's' : ''}',
      child: IconButton(
        key: const ValueKey('home_bell'),
        onPressed: onTap,
        icon: Stack(
          clipBehavior: Clip.none,
          children: [
            const Icon(
              Icons.notifications_none_rounded,
              size: 28,
              color: AppColors.ink,
            ),
            if (count > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  key: const ValueKey('home_bell_badge'),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  decoration: const BoxDecoration(
                    color: AppColors.debit,
                    borderRadius: BorderRadius.all(Radius.circular(9)),
                  ),
                  child: Center(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

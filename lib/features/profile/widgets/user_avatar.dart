import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/widgets/home_header.dart';

/// La photo de l'utilisateur dans un cercle, ses initiales sur fond orange doux à défaut.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.name,
    this.photo,
    this.size = 56,
    this.ring = false,
    super.key,
  });

  final String name;
  final Uint8List? photo;
  final double size;

  /// Liseré orange autour de la photo (écran Profil).
  final bool ring;

  @override
  Widget build(BuildContext context) {
    final bytes = photo;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.primarySoft,
        border: ring ? Border.all(color: AppColors.primary, width: 3) : null,
        image: bytes == null
            ? null
            : DecorationImage(image: MemoryImage(bytes), fit: BoxFit.cover),
      ),
      alignment: Alignment.center,
      child: bytes == null
          ? Text(
              initialsOf(name),
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                color: AppColors.primaryDark,
              ),
            )
          : null,
    );
  }
}

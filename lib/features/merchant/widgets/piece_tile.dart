import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// Une pièce à fournir (CNI recto, CNI verso, photo), comme sur la maquette : une carte avec
/// son icône. Pointillés gris tant qu'elle manque, bordure verte et « Ajoutée » ensuite.
class PieceTile extends StatelessWidget {
  const PieceTile({
    required this.icon,
    required this.label,
    required this.added,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final bool added;
  final VoidCallback onTap;

  static const Color _addedBackground = Color(0xFFF3FBF6);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: added
          ? '$label, ajoutée. Appuyer pour reprendre'
          : '$label, à photographier',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: CustomPaint(
          painter: added ? null : const _DashedBorderPainter(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            decoration: added
                ? BoxDecoration(
                    color: _addedBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.credit, width: 2),
                  )
                : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icon,
                    size: 34,
                    color: added ? AppColors.credit : AppColors.ink,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (added)
                    const Row(
                      key: ValueKey('piece_added'),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check, size: 16, color: AppColors.credit),
                        SizedBox(width: 4),
                        Text(
                          'Ajoutée',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.credit,
                          ),
                        ),
                      ],
                    )
                  else
                    const Text(
                      'Prendre une\nphoto',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cadre en pointillés gris arrondi.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFCCCCCC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        canvas.drawPath(metric.extractPath(distance, distance + 6), paint);
        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

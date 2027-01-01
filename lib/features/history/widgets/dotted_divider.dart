import 'package:flutter/material.dart';

/// Un trait en pointillés, comme entre les lignes du détail d'une transaction.
class DottedDivider extends StatelessWidget {
  const DottedDivider({this.color = const Color(0xFFD9D9D9), super.key});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 6).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < count; i++)
              SizedBox(
                width: 3,
                height: 1,
                child: DecoratedBox(decoration: BoxDecoration(color: color)),
              ),
          ],
        );
      },
    );
  }
}

import 'package:flutter/material.dart';

/// Page dont le contenu est centré (au milieu de l'écran, sur une largeur raisonnable) et
/// qui défile quand le clavier ou un petit écran prend la place.
class CenteredScroll extends StatelessWidget {
  const CenteredScroll({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.maxWidth = 440,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - padding.vertical,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

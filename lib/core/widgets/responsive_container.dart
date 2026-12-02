import 'package:flutter/material.dart';

/// Centraliza o conteúdo em telas maiores (tablets e desktops) com largura
/// máxima confortável, preservando 100% da largura útil em celulares.
class ResponsiveContentContainer extends StatelessWidget {
  const ResponsiveContentContainer({
    required this.child,
    this.maxWidth = 1180,
    super.key,
  });

  final Widget child;
  final double maxWidth;

  static int gridColumnsFor(double width) {
    if (width >= 1080) return 4;
    if (width >= 720) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

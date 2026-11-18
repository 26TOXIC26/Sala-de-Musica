import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

class PreserveImageColors extends StatelessWidget {
  const PreserveImageColors({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final isLight = Theme.of(context).brightness == Brightness.light;
    if (!isLight) return child;
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(
        AppTheme.lightColorFilterInverseMatrix,
      ),
      child: child,
    );
  }
}

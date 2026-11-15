import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

/// Preserves the original colors of an image, avatar, or logo when running
/// in light mode.
///
/// In light mode, the app applies [AppTheme.lightColorFilterMatrix] to render
/// a clean light theme. This widget applies the inverse filter
/// [AppTheme.lightColorFilterInverseMatrix] so that photos, album artwork,
/// and brand logos appear in their true, un-inverted colors.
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

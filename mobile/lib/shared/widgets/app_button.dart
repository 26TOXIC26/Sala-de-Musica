import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'preserve_image_colors.dart';

enum AppButtonSize { large, small }

Color withStateVeil(
  Color background,
  Color foreground,
  Set<WidgetState> states,
) {
  if (states.contains(WidgetState.disabled)) return background;
  if (states.contains(WidgetState.pressed) ||
      states.contains(WidgetState.focused)) {
    return Color.alphaBlend(foreground.withValues(alpha: 0.12), background);
  }
  if (states.contains(WidgetState.hovered)) {
    return Color.alphaBlend(foreground.withValues(alpha: 0.08), background);
  }
  return background;
}

class AppButtonBase extends StatelessWidget {
  const AppButtonBase({
    super.key,
    required this.label,
    required this.onPressed,
    required this.textStyle,
    required this.foreground,
    required this.background,
    required this.height,
    required this.radius,
    this.fillWidth = true,
    this.horizontalPadding = 16,
    this.gap = 6,
    this.border,
    this.shadows = const [],
    this.iconAsset,
    this.iconColor,
    this.isLoading = false,
    this.statesController,
  });

  final String label;

  final VoidCallback? onPressed;

  final TextStyle textStyle;

  final Color foreground;

  final Color background;

  final double height;

  final double radius;

  final bool fillWidth;

  final double horizontalPadding;

  final double gap;

  final Color? border;

  final List<BoxShadow> shadows;

  final String? iconAsset;

  final Color? iconColor;

  final bool isLoading;

  final WidgetStatesController? statesController;

  Color _backgroundFor(Set<WidgetState> states) {
    return withStateVeil(background, foreground, states);
  }

  Widget _icon() {
    final icon = SvgPicture.asset(
      iconAsset!,
      colorFilter: iconColor == null
          ? null
          : ColorFilter.mode(iconColor!, BlendMode.srcIn),
    );
    return iconColor == null ? PreserveImageColors(child: icon) : icon;
  }

  Widget _content() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (iconAsset != null) ...[_icon(), SizedBox(width: gap)],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textStyle.copyWith(color: foreground),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final looksDisabled = onPressed == null && !isLoading;

    final content = _content();

    Widget button = FilledButton(
      onPressed: isLoading ? null : onPressed,
      statesController: statesController,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(_backgroundFor),
        foregroundColor: WidgetStatePropertyAll(foreground),
        overlayColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: horizontalPadding),
        ),
        minimumSize: WidgetStatePropertyAll(
          Size(fillWidth ? double.infinity : 0, height),
        ),
        fixedSize: WidgetStatePropertyAll(Size.fromHeight(height)),
        elevation: const WidgetStatePropertyAll(0),
        shadowColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        surfaceTintColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: border == null
                ? BorderSide.none
                : BorderSide(
                    color: border!,
                    strokeAlign: BorderSide.strokeAlignInside,
                  ),
          ),
        ),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        splashFactory: NoSplash.splashFactory,
        visualDensity: VisualDensity.standard,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Opacity(
            opacity: isLoading ? 0 : 1,
            alwaysIncludeSemantics: true,
            child: content,
          ),
          if (isLoading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
                semanticsLabel: 'Loading',
              ),
            ),
        ],
      ),
    );

    if (shadows.isNotEmpty) {
      button = DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadows,
        ),
        child: button,
      );
    }

    return Opacity(opacity: looksDisabled ? 0.4 : 1, child: button);
  }
}

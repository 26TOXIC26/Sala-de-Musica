import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import 'preserve_image_colors.dart';

/// The two sizes of a button in the design.
enum AppButtonSize {
  /// 52 pixels high, round corners, as wide as the space it has.
  /// Figma: the big buttons, like "Create account".
  large,

  /// 32 pixels high, a pill, as wide as its text.
  /// Figma: the small buttons, like "Accept" or "Reject".
  small,
}

/// The color of a button in a state: the normal color, with a veil of the text
/// color on it when the button is pressed or focused (12%) or hovered (8%). A
/// disabled button has no veil.
///
/// The 3 buttons and the small icon buttons of the top bar all use this rule,
/// so they all react the same way.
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

/// The engine of the 3 buttons of the app (`PrimaryButton`, `SecondaryButton`
/// and `SocialButton`).
///
/// **Do not use it in a page.** Each of the 3 buttons gives it its look (colors,
/// size, text style). This class does what is the same for all of them:
///
/// - the 4 states: *normal*, *pressed*, *disabled* and *loading*,
/// - the icon on the left of the text,
/// - the sizes of the design.
///
/// Figma only draws the normal state. The other 3 are our choices:
///
/// - **pressed** (and hovered, and focused with the keyboard): the color of
///   the button gets a veil of the text color (12% when pressed or focused, 8%
///   when hovered),
/// - **disabled** (`onPressed` is `null`): the whole button at 40%,
/// - **loading** (`isLoading`): a small spinner instead of the text. The button
///   keeps its size, and a tap does nothing.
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

  /// The text of the button.
  final String label;

  /// What happens on a tap. `null` means: the button is disabled.
  final VoidCallback? onPressed;

  /// The look of the text (the color is [foreground]).
  final TextStyle textStyle;

  /// The color of the text, and of the spinner.
  final Color foreground;

  /// The color of the button.
  final Color background;

  /// The height in pixels.
  final double height;

  /// The roundness of the corners in pixels (999 makes a pill).
  final double radius;

  /// `true`: the button is as wide as the space it has. `false`: as wide as
  /// its content.
  final bool fillWidth;

  /// The space on the left and on the right of the content.
  final double horizontalPadding;

  /// The space between the icon and the text.
  final double gap;

  /// The color of a 1 pixel line inside the edge, or `null` for no line.
  final Color? border;

  /// The shadows behind the button.
  final List<BoxShadow> shadows;

  /// An SVG file from `assets/icons`, shown on the left of the text.
  final String? iconAsset;

  /// The icon is painted in this color. `null` keeps the colors of the file
  /// (for the logo of Google).
  final Color? iconColor;

  /// `true`: a spinner instead of the text, and taps do nothing.
  final bool isLoading;

  /// Flutter's own list of the states of a button (pressed, hovered...). Only
  /// the style guide gives one, to show the *pressed* look without a finger.
  final WidgetStatesController? statesController;

  /// The color of the button in a state (see [withStateVeil]).
  ///
  /// We change the color of the button (and not the "ink" of Material) so the
  /// look is the same for a real finger and for the style guide, which gives a
  /// `statesController` that already says "pressed".
  Color _backgroundFor(Set<WidgetState> states) {
    return withStateVeil(background, foreground, states);
  }

  /// The icon. One with no [iconColor] has its own colors (the logo of Google): it is a
  /// picture, so it keeps them in light mode.
  Widget _icon() {
    final icon = SvgPicture.asset(
      iconAsset!,
      colorFilter: iconColor == null
          ? null
          : ColorFilter.mode(iconColor!, BlendMode.srcIn),
    );
    return iconColor == null ? PreserveImageColors(child: icon) : icon;
  }

  /// The icon and the text, in a row.
  Widget _content() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (iconAsset != null) ...[_icon(), SizedBox(width: gap)],
        // A text that is too long ends with "…" and never breaks the button.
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
    // A loading button looks normal (not pale): it is busy, not disabled.
    final looksDisabled = onPressed == null && !isLoading;

    final content = _content();

    Widget button = FilledButton(
      // While loading, a tap does nothing.
      onPressed: isLoading ? null : onPressed,
      statesController: statesController,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(_backgroundFor),
        foregroundColor: WidgetStatePropertyAll(foreground),
        // No ink on top: the veil is already in the color of the button.
        overlayColor: WidgetStatePropertyAll(AppColors.surfaceTransparent),
        padding: WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: horizontalPadding),
        ),
        // `double.infinity` as a width means "all the space that I have".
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
                    // Inside the edge: the line does not make the button bigger.
                    strokeAlign: BorderSide.strokeAlignInside,
                  ),
          ),
        ),
        // The button is exactly as high as Figma says (not 48 pixels at least).
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        // No big ripple: the design only has a veil.
        splashFactory: NoSplash.splashFactory,
        visualDensity: VisualDensity.standard,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // While loading, the content stays (hidden) so the button keeps its
          // size, and a screen reader still reads the text.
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

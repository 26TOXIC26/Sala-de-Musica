import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// A rounded button of the Events cards (*Join Room*, *Accept*, *Decline*): corners
/// of 12, a text with an optional icon before it.
///
/// The three buttons of Figma have different heights (48 and 40), colors, texts and
/// shadows, so the card gives all of them. Put it in an `Expanded` to make it as wide
/// as the space it has; alone in a `Row` it is as wide as its text plus the padding.
class EventButton extends StatelessWidget {
  const EventButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.height,
    required this.background,
    required this.foreground,
    required this.textStyle,
    this.iconAsset,
    this.iconSize,
    this.gap = 6,
    this.horizontalPadding = 16,
    this.shadows,
  });

  /// The text of the button (a screen reader says it too).
  final String label;

  /// What happens on a tap.
  final VoidCallback onPressed;

  /// 48 for *Join Room*, 40 for *Accept* and *Decline*.
  final double height;

  /// The color of the button.
  final Color background;

  /// The color of the text and of the icon.
  final Color foreground;

  /// The style of the text, without the color (that is [foreground]).
  final TextStyle textStyle;

  /// An SVG file of `assets/icons`, before the text.
  final String? iconAsset;

  /// The size of the icon: the numbers of Figma. `null` keeps the size of the file.
  final Size? iconSize;

  /// The space between the icon and the text.
  final double gap;

  /// The space on each side of the content.
  final double horizontalPadding;

  /// The shadow, if the button has one (*Join Room*).
  final List<BoxShadow>? shadows;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(12);
    return Semantics(
      container: true,
      button: true,
      enabled: true,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: shadows,
          ),
          child: Material(
            color: background,
            borderRadius: borderRadius,
            child: InkWell(
              onTap: onPressed,
              borderRadius: borderRadius,
              child: SizedBox(
                height: height,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: Center(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (iconAsset != null) ...[
                          SvgPicture.asset(
                            iconAsset!,
                            width: iconSize?.width,
                            height: iconSize?.height,
                            colorFilter: ColorFilter.mode(
                              foreground,
                              BlendMode.srcIn,
                            ),
                          ),
                          SizedBox(width: gap),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle.copyWith(color: foreground),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

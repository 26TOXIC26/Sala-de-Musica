import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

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

  final String label;

  final VoidCallback onPressed;

  final double height;

  final Color background;

  final Color foreground;

  final TextStyle textStyle;

  final String? iconAsset;

  final Size? iconSize;

  final double gap;

  final double horizontalPadding;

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

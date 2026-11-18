import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_tappable.dart';

class PressableSurface extends StatefulWidget {
  const PressableSurface({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.shape = BoxShape.rectangle,
    this.color = AppColors.surfaceChip,
    this.hoverColor,
    this.borderColor = AppColors.borderSubtle,
    this.hoverBorderColor,
    this.shadows = const [],
    this.padding = EdgeInsets.zero,
    this.pressedScale = 0.97,
  });

  final VoidCallback? onTap;

  final Widget child;

  final BorderRadius borderRadius;

  final BoxShape shape;

  final Color color;
  final Color? hoverColor;

  final Color borderColor;
  final Color? hoverBorderColor;

  final List<BoxShadow> shadows;

  final EdgeInsetsGeometry padding;

  final double pressedScale;

  static const Duration duration = Duration(milliseconds: 150);

  @override
  State<PressableSurface> createState() => _PressableSurfaceState();
}

class _PressableSurfaceState extends State<PressableSurface> {
  bool _hovered = false;
  bool _pressed = false;

  void _hover(bool value) {
    if (_hovered != value) setState(() => _hovered = value);
  }

  void _press(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.onTap != null;
    final hovered = active && _hovered;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : PressableSurface.duration;
    final round = widget.shape == BoxShape.circle;

    final box = AnimatedContainer(
      duration: duration,
      curve: Curves.easeOut,
      padding: widget.padding,
      decoration: BoxDecoration(
        color: hovered ? (widget.hoverColor ?? widget.color) : widget.color,
        shape: widget.shape,
        borderRadius: round ? null : widget.borderRadius,
        border: Border.all(
          color: hovered
              ? (widget.hoverBorderColor ?? widget.borderColor)
              : widget.borderColor,
        ),
        boxShadow: widget.shadows,
      ),
      child: widget.child,
    );
    if (!active) return box;

    return AppTappable(
      onTap: widget.onTap,
      borderRadius: round ? BorderRadius.circular(999) : widget.borderRadius,
      child: MouseRegion(
        onEnter: (_) => _hover(true),
        onExit: (_) => _hover(false),
        child: Listener(
          onPointerDown: (_) => _press(true),
          onPointerUp: (_) => _press(false),
          onPointerCancel: (_) => _press(false),
          child: AnimatedScale(
            scale: _pressed ? widget.pressedScale : 1,
            duration: duration == Duration.zero
                ? Duration.zero
                : const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            child: box,
          ),
        ),
      ),
    );
  }
}

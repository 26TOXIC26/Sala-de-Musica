import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import 'app_tappable.dart';

/// A box that can be tapped and that answers to the finger, the mouse and the keyboard, the
/// way a carefully made app does:
///
/// - **under the mouse** it goes to [hoverColor] and [hoverBorderColor] (a computer);
/// - **while it is pressed** it is a little smaller ([pressedScale]), so the finger feels the
///   tap;
/// - **with the Tab key** it shows the cyan ring of [AppTappable];
/// - every change is a short, soft move (150 ms), and no move at all when the phone asks
///   for fewer animations.
///
/// It is only the look and the feedback: the caller wraps it in `Semantics` and gives the
/// [onTap]. A box with no [onTap] is drawn the same, with no feedback.
///
/// ```dart
/// PressableSurface(
///   onTap: openEvents,
///   borderRadius: BorderRadius.circular(16),
///   hoverColor: AppColors.surfaceCard,
///   child: const Text('Join Event'),
/// )
/// ```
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

  /// What a tap does. `null`: the box has no feedback.
  final VoidCallback? onTap;

  final Widget child;

  /// The corners of a [BoxShape.rectangle] (and of the focus ring).
  final BorderRadius borderRadius;

  /// [BoxShape.circle] makes a round button.
  final BoxShape shape;

  /// The color at rest, and under the mouse ([hoverColor], the same when `null`).
  final Color color;
  final Color? hoverColor;

  /// The thin line around the box, at rest and under the mouse.
  final Color borderColor;
  final Color? hoverBorderColor;

  final List<BoxShadow> shadows;

  final EdgeInsetsGeometry padding;

  /// How much smaller the box is while it is pressed (1: not at all).
  final double pressedScale;

  /// How long a change of the look takes.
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

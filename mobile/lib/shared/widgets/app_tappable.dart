import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// A part of a page that acts as a button but is not drawn as one (a card, a cover,
/// a link made of words): a tap runs [onTap].
///
/// On a computer (the web, bonus VI.1) it also behaves like a real button: the
/// mouse shows the hand over it, the Tab key reaches it and Enter or Space press
/// it, and while the keyboard is used a cyan ring of 2 shows which one is chosen.
/// The ring is drawn over the child and takes no room, and it never shows on a
/// phone (no keyboard focus there), so the look of Figma does not change.
///
/// Use it instead of a bare `GestureDetector` with an `onTap`. With no [onTap] it
/// is only its child.
class AppTappable extends StatefulWidget {
  const AppTappable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.behavior = HitTestBehavior.opaque,
  });

  /// What a tap, a click, Enter or Space does. `null`: nothing (no cursor, no
  /// focus).
  final VoidCallback? onTap;

  final Widget child;

  /// The corners of the focus ring (the corners of the child).
  final BorderRadius borderRadius;

  /// Which taps count (see `GestureDetector.behavior`): by default the whole box,
  /// its empty parts too.
  final HitTestBehavior behavior;

  @override
  State<AppTappable> createState() => _AppTappableState();
}

class _AppTappableState extends State<AppTappable> {
  /// `true` while the keyboard has chosen this part.
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    if (onTap == null) return widget.child;
    return FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowFocusHighlight: (focused) => setState(() => _focused = focused),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (intent) {
            onTap();
            return null;
          },
        ),
      },
      child: GestureDetector(
        onTap: onTap,
        behavior: widget.behavior,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: _focused
              ? BoxDecoration(
                  border: Border.all(color: AppColors.actionPrimary, width: 2),
                  borderRadius: widget.borderRadius,
                )
              : const BoxDecoration(),
          child: widget.child,
        ),
      ),
    );
  }
}

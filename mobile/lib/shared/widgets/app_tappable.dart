import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class AppTappable extends StatefulWidget {
  const AppTappable({
    super.key,
    required this.onTap,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.behavior = HitTestBehavior.opaque,
  });

  final VoidCallback? onTap;

  final Widget child;

  final BorderRadius borderRadius;

  final HitTestBehavior behavior;

  @override
  State<AppTappable> createState() => _AppTappableState();
}

class _AppTappableState extends State<AppTappable> {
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

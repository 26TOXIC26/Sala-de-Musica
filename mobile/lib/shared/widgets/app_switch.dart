import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

/// The on and off switch: a small pill with a round thumb.
///
/// Figma: the Switch of the *List row* (`17:52433` on, `17:52446` off): 44 x 24, corners
/// all round, 2 inside, a thumb of 20. **On:** the main cyan, the thumb dark and at the
/// right. **Off:** the raised color, the thumb soft grey and at the left.
///
/// It only **draws** the state: the thing that holds it (a [SwitchRow]) hears the taps and
/// tells a screen reader. The thumb slides in a moment.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.value});

  final bool value;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 24,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: value ? AppColors.actionPrimary : AppColors.surfaceRaised,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 150),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: value ? AppColors.textOnPrimary : AppColors.textSoft,
              shape: BoxShape.circle,
            ),
            child: const SizedBox(width: 20, height: 20),
          ),
        ),
      ),
    );
  }
}

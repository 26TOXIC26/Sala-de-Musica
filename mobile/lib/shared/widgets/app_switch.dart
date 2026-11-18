import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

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

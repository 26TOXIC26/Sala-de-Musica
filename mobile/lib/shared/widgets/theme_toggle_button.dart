import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../data/theme_controller.dart';
import 'header_round_button.dart';

/// The round button ([HeaderRoundButton], 36 pixels) that toggles between Dark and Light mode.
class ThemeToggleButton extends ConsumerWidget {
  const ThemeToggleButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeControllerProvider);
    final isDark = mode == ThemeMode.dark;

    void toggle() => ref.read(themeControllerProvider.notifier).toggle();

    return Semantics(
      button: true,
      label: isDark ? 'Switch to light mode' : 'Switch to dark mode',
      onTap: toggle,
      excludeSemantics: true,
      child: HeaderRoundButton(
        onTap: toggle,
        child: SvgPicture.asset(
          isDark ? 'assets/icons/sun_16.svg' : 'assets/icons/moon_16.svg',
          width: 16,
          height: 16,
          colorFilter: const ColorFilter.mode(
            AppColors.textPrimary,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_tabs.dart';

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.miniPlayer,
  });

  final int currentIndex;

  final ValueChanged<int> onTap;

  final Widget? miniPlayer;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(boxShadow: AppShadows.bottomBar),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.backgroundPage.withValues(alpha: 0.95),
              border: const Border(
                top: BorderSide(color: AppColors.borderSubtle),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (miniPlayer case final card?)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: card,
                        ),
                      SizedBox(
                        height: 64,
                        child: Row(
                          children: [
                            for (var i = 0; i < appTabs.length; i++)
                              Expanded(
                                child: _BarItem(
                                  tab: appTabs[i],
                                  selected: i == currentIndex,
                                  onTap: () => onTap(i),
                                ),
                              ),
                          ],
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
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  static const double _pillWidth = 56;
  static const double _pillHeight = 28;

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;

    final labelStyle =
        (selected ? AppText.body12SemiBold : AppText.body12Medium).copyWith(
          color: color,
          height: 16 / 12,
          letterSpacing: 0.24,
        );
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);

    return Semantics(
      button: true,
      selected: selected,
      label: tab.label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: _pillWidth,
                height: _pillHeight,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.surfaceTealTint
                      : AppColors.surfaceTransparent,
                  borderRadius: BorderRadius.circular(_pillHeight / 2),
                ),
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Center(
                    child: SvgPicture.asset(
                      tab.icon,
                      width: tab.iconWidth,
                      height: tab.iconHeight,
                      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(tab.label, style: labelStyle),
            ],
          ),
        ),
      ),
    );
  }
}

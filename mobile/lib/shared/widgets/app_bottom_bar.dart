import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// One tab of the bar: its name and its icon.
class _BarTab {
  const _BarTab({
    required this.label,
    required this.icon,
    required this.iconWidth,
    required this.iconHeight,
  });

  final String label;

  /// The SVG file of the icon (exported from Figma).
  final String icon;

  /// The size of the icon in Figma. Each icon has its own size.
  final double iconWidth;
  final double iconHeight;
}

/// The bottom bar with the 4 tabs: Home, Events, Playlists, Profile.
///
/// Figma: the `Nav` of the frame "Music Room — Home & Discovery" (`1:1077`).
/// The mini player that sits above the tabs in Figma comes later (Phase 3).
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  /// Which tab is open: 0 is Home, 1 is Events, 2 is Playlists, 3 is Profile.
  final int currentIndex;

  /// Called with the number of the tab that the user taps.
  final ValueChanged<int> onTap;

  static const List<_BarTab> _tabs = [
    _BarTab(
      label: 'Home',
      icon: 'assets/icons/nav_home.svg',
      iconWidth: 16,
      iconHeight: 18,
    ),
    _BarTab(
      label: 'Events',
      icon: 'assets/icons/nav_events.svg',
      iconWidth: 18,
      iconHeight: 20,
    ),
    _BarTab(
      label: 'Playlists',
      icon: 'assets/icons/nav_playlists.svg',
      iconWidth: 19,
      iconHeight: 14,
    ),
    _BarTab(
      label: 'Profile',
      icon: 'assets/icons/nav_profile.svg',
      iconWidth: 16,
      iconHeight: 16,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // The bar is built from the outside to the inside:
    // shadow, then blur, then the dark color, then the row of tabs.
    return DecoratedBox(
      // The shadow above the bar. It is outside of the `ClipRect` below, so
      // the clip does not cut it.
      decoration: const BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Color(0x66000000), // black at 40%
            offset: Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: ClipRect(
        // `BackdropFilter` blurs what is behind the bar (the page). The
        // `ClipRect` keeps the blur inside the bar.
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: ColoredBox(
            // The page color at 95%, so the blurred page shows a little.
            color: AppColors.backgroundPage.withValues(alpha: 0.95),
            // `Material` is here so the tabs can show a touch effect on top of
            // the color above.
            child: Material(
              type: MaterialType.transparency,
              // `SafeArea` lifts the bar above the "home line" of some phones.
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: SizedBox(
                    height: 64,
                    child: Row(
                      // The free space is shared evenly around the 4 tabs.
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          _BarItem(
                            tab: _tabs[i],
                            selected: i == currentIndex,
                            onTap: () => onTap(i),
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

/// One tab: the icon, and the name under it.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _BarTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The open tab is cyan. The others are soft grey.
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;

    // Figma has no text style for these names (the original frames use raw
    // values): Inter Medium 12, line 16, letter spacing 0.24.
    final labelStyle = AppText.body12Medium.copyWith(
      color: color,
      height: 16 / 12,
      letterSpacing: 0.24,
    );

    return Semantics(
      // What a screen reader says: "Home, button, selected".
      button: true,
      selected: selected,
      label: tab.label,
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          // A finger needs at least 44 x 44 pixels to hit a button.
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // The SVG file has its own color. `colorFilter` paints it with
              // the color of the state (cyan or grey).
              SvgPicture.asset(
                tab.icon,
                width: tab.iconWidth,
                height: tab.iconHeight,
                colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
              ),
              const SizedBox(height: 2),
              Text(tab.label, style: labelStyle),
            ],
          ),
        ),
      ),
    );
  }
}

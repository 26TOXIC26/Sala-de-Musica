import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import 'app_tabs.dart';

/// The bottom bar with the 4 tabs: Home, Events, Playlists, Profile.
///
/// Figma: the `Nav` of the frame "Music Room — Home & Discovery" (`1:1077`), refined for
/// Sala de Musica: a thin line on top, the four tabs of the same width (a big place for a
/// finger), every icon in a box of 24 so the four names are on one line, and the open tab
/// on a soft teal pill with its name in semi bold.
/// [miniPlayer] sits above the tabs inside the same blur, like the card of
/// `1:1058` in Figma.
class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.miniPlayer,
  });

  /// Which tab is open: 0 is Home, 1 is Events, 2 is Playlists, 3 is Profile.
  final int currentIndex;

  /// Called with the number of the tab that the user taps.
  final ValueChanged<int> onTap;

  /// What is drawn above the tabs, or `null` for nothing. It brings its own 4
  /// pixels of room under it.
  final Widget? miniPlayer;

  @override
  Widget build(BuildContext context) {
    // The bar is built from the outside to the inside:
    // shadow, then blur, then the dark color, then the row of tabs.
    return DecoratedBox(
      // The shadow above the bar. It is outside of the `ClipRect` below, so
      // the clip does not cut it.
      decoration: BoxDecoration(boxShadow: AppShadows.bottomBar),
      child: ClipRect(
        // `BackdropFilter` blurs what is behind the bar (the page). The
        // `ClipRect` keeps the blur inside the bar.
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: DecoratedBox(
            decoration: BoxDecoration(
              // The page color at 95%, so the blurred page shows a little.
              color: AppColors.backgroundPage.withValues(alpha: 0.95),
              // The thin line that separates the bar from the page.
              border: const Border(
                top: BorderSide(color: AppColors.borderSubtle),
              ),
            ),
            // `Material` is here so the tabs can show a touch effect on top of
            // the color above.
            child: Material(
              type: MaterialType.transparency,
              // `SafeArea` lifts the bar above the "home line" of some phones.
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // The card keeps its 20 pixels from the edges of the screen (12 of
                      // the bar and 8 here), as in Figma.
                      // (`?x` adds x to the list only when it is not null.)
                      if (miniPlayer case final card?)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: card,
                        ),
                      SizedBox(
                        height: 64,
                        child: Row(
                          // The 4 tabs have the same width.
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

/// One tab: the icon on its pill, and the name under it.
class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  /// The pill behind the icon of the open tab.
  static const double _pillWidth = 56;
  static const double _pillHeight = 28;

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // The open tab is teal. The others are soft grey.
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;

    // Inter, 12, line 16, letter spacing 0.24: Medium, and Semi Bold for the open tab.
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
      // What a screen reader says: "Home, button, selected".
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
                // Every icon has its own size (Figma): a box of 24 puts the
                // four names on one line.
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: Center(
                    // The SVG file has its own color. `colorFilter` paints it with
                    // the color of the state (teal or grey).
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

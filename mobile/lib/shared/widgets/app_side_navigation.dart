import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import 'app_tabs.dart';

/// The 4 tabs on the left side of a wide window (bonus VI.1). A phone has them at
/// the bottom ([AppBottomBar]); a tablet or a computer has the room on the side,
/// and the pages keep the whole height.
///
/// Figma draws no wide frame, so this bar takes the pieces of the bottom bar: the
/// same icons and names, cyan for the open tab and soft grey for the others, on
/// the color of the page.
///
/// - A [WindowSize.medium] window gets a narrow rail ([AppLayout.railWidth]): the
///   icon with its name under it, like the bottom bar.
/// - [extended] (an [WindowSize.expanded] or [WindowSize.large] window) gets a side
///   bar ([AppLayout.sideBarWidth]): the name of the app on top, then each icon
///   with its name beside it.
///
/// The open tab sits on a soft cyan tint, so it is seen from far on a big screen.
class AppSideNavigation extends StatelessWidget {
  const AppSideNavigation({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.extended = false,
  });

  /// Which tab is open: 0 is Home, 1 is Events, 2 is Playlists, 3 is Profile.
  final int currentIndex;

  /// Called with the number of the tab that the user taps.
  final ValueChanged<int> onTap;

  /// `true`: the wide side bar with the name of the app; `false`: the rail.
  final bool extended;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: extended ? AppLayout.sideBarWidth : AppLayout.railWidth,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.backgroundPage,
          // A thin line between the bar and the page.
          border: Border(right: BorderSide(color: AppColors.surfaceChip)),
        ),
        child: Material(
          type: MaterialType.transparency,
          // The bar keeps the room of a notch on the left (a phone held
          // sideways) and at the top. Its tabs scroll when the window is very
          // low (a phone held sideways is 360 high).
          child: SafeArea(
            right: false,
            bottom: false,
            child: SingleChildScrollView(
              primary: false,
              padding: EdgeInsets.symmetric(
                horizontal: extended ? 16 : 8,
                vertical: 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Brand(extended: extended),
                  SizedBox(height: extended ? 32 : 24),
                  for (var i = 0; i < appTabs.length; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    _SideItem(
                      tab: appTabs[i],
                      selected: i == currentIndex,
                      extended: extended,
                      onTap: () => onTap(i),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The top of the bar: the radio sign of the app (the tile of the Welcome page),
/// and in the wide bar the name of the app beside it.
class _Brand extends StatelessWidget {
  const _Brand({required this.extended});

  final bool extended;

  @override
  Widget build(BuildContext context) {
    // The tile of the Welcome page: the radio sign on the raised color.
    final sign = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: SvgPicture.asset(
        'assets/icons/radio_logo.svg',
        width: 24,
        height: 24,
      ),
    );
    if (!extended) {
      return ExcludeSemantics(child: Center(child: sign));
    }
    return Semantics(
      header: true,
      label: 'Music Room',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            sign,
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Music Room',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.title18,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One tab of the side bar.
class _SideItem extends StatelessWidget {
  const _SideItem({
    required this.tab,
    required this.selected,
    required this.extended,
    required this.onTap,
  });

  final AppTab tab;
  final bool selected;
  final bool extended;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.actionPrimary : AppColors.textSoft;
    final icon = SizedBox(
      // Every icon has its own size: a box of 24 keeps the names in one line.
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
    );

    final Widget content;
    if (extended) {
      content = SizedBox(
        height: 48,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style:
                      (selected ? AppText.body14SemiBold : AppText.body14Medium)
                          .copyWith(color: color),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      content = SizedBox(
        height: 64,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            icon,
            const SizedBox(height: 4),
            // The same name as in the bottom bar: Inter Medium 12, line 16.
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppText.body12Medium.copyWith(
                color: color,
                height: 16 / 12,
                letterSpacing: 0.24,
              ),
            ),
          ],
        ),
      );
    }

    return Semantics(
      // What a screen reader says: "Home, button, selected" (like the bottom bar).
      button: true,
      selected: selected,
      label: tab.label,
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? AppColors.surfaceTealTint
            : AppColors.surfaceTransparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: content,
        ),
      ),
    );
  }
}

/// Tells the pages of the tabs whether the side bar shows the name of the app (an
/// [WindowSize.expanded] or [WindowSize.large] window). Their header ([AppHeader])
/// then shows the name of the page instead, so `Music Room` is not written twice
/// side by side. Outside of the frame of the tabs (or on a phone) it is `false`.
class SideBarBrandScope extends InheritedWidget {
  const SideBarBrandScope({
    super.key,
    required this.shown,
    required super.child,
  });

  /// `true` when the side bar shows the name of the app.
  final bool shown;

  /// What the nearest scope says, or `false` when there is none.
  static bool shownOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<SideBarBrandScope>()
            ?.shown ??
        false;
  }

  @override
  bool updateShouldNotify(SideBarBrandScope oldWidget) {
    return oldWidget.shown != shown;
  }
}

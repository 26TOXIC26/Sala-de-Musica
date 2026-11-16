import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/player/mini_player_bar.dart';
import '../../features/player/mini_player_dock.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../../shared/widgets/app_side_navigation.dart';
import '../theme/app_layout.dart';

/// The frame around the 4 tabs: the page of the open tab, the tabs, and the mini
/// player. It follows the size of the window (bonus VI.1):
///
/// - a phone ([WindowSize.compact]): the bottom bar of Figma, with the mini player
///   above the tabs;
/// - a tablet, a phone held sideways or a small window of a computer
///   ([WindowSize.medium], [WindowSize.expanded]): the tabs in a rail on the left
///   ([AppSideNavigation]), which leaves the pages most of the width;
/// - a computer ([WindowSize.large], and not short): the wide side bar with the
///   name of the app.
///
/// On a wide window the mini player floats at the bottom of the pages, in the
/// middle ([MiniPlayerDock]). The pages get the room that the bars take through
/// the bottom padding of the frame (`MediaQuery.paddingOf(context).bottom`), as on
/// a phone, and a short message (a snack bar) floats above them.
///
/// The open tab and its pages stay when the window changes its size: the tree of
/// the frame is the same at every size (only the bars come and go), so the pages
/// are never built again from nothing.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  /// It knows which tab is open (`currentIndex`), it shows the page of that
  /// tab (it is a widget), and it can open another tab (`goBranch`).
  final StatefulNavigationShell navigationShell;

  /// `true` when a window of [size] shows the wide side bar with the name of the
  /// app; otherwise a wide window shows the rail.
  static bool showsSideBar(Size size) {
    return WindowSize.forWidth(size.width) == WindowSize.large &&
        !AppLayout.isShort(size.height);
  }

  void _openTab(int index) {
    navigationShell.goBranch(
      index,
      // A tap on the tab that is already open goes back to the first page of
      // that tab.
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.sizeOf(context);
    final phone = WindowSize.forWidth(window.width).isCompact;
    final sideBar = showsSideBar(window);
    final barWidth = sideBar ? AppLayout.sideBarWidth : AppLayout.railWidth;
    return Scaffold(
      // The page goes down behind the bottom bar (and behind the floating mini
      // player of a wide window): the blur of the bar has something to blur.
      extendBody: true,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!phone)
            AppSideNavigation(
              currentIndex: navigationShell.currentIndex,
              extended: sideBar,
              onTap: _openTab,
            ),
          Expanded(
            // The key keeps the pages when the side bar comes or goes.
            key: const ValueKey('tab-pages'),
            child: SideBarBrandScope(
              // The wide side bar shows the name of the app: the headers of the
              // pages show their own name instead.
              shown: sideBar,
              // (The context of the body, which knows the room of the bars.)
              child: Builder(
                builder: (body) => MediaQuery.removePadding(
                  context: body,
                  // The side bar is on the left and keeps the room of a notch
                  // there: the pages must not keep it a second time.
                  removeLeft: !phone,
                  child: navigationShell,
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: phone
          ? AppBottomBar(
              // The song that plays, above the tabs (only while there is one).
              miniPlayer: const MiniPlayerBar(),
              currentIndex: navigationShell.currentIndex,
              onTap: _openTab,
            )
          : Padding(
              // Beside the side bar: the card floats in the middle of the pages.
              // (The empty room on the left lets the taps go to the side bar.)
              padding: EdgeInsets.only(left: barWidth),
              child: const MiniPlayerDock(),
            ),
    );
  }
}

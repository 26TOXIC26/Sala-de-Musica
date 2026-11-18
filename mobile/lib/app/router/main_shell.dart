import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/player/mini_player_bar.dart';
import '../../features/player/mini_player_dock.dart';
import '../../shared/widgets/app_bottom_bar.dart';
import '../../shared/widgets/app_side_navigation.dart';
import '../theme/app_layout.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static bool showsSideBar(Size size) {
    return WindowSize.forWidth(size.width) == WindowSize.large &&
        !AppLayout.isShort(size.height);
  }

  void _openTab(int index) {
    navigationShell.goBranch(
      index,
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
            key: const ValueKey('tab-pages'),
            child: SideBarBrandScope(
              shown: sideBar,
              child: Builder(
                builder: (body) => MediaQuery.removePadding(
                  context: body,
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
              miniPlayer: const MiniPlayerBar(),
              currentIndex: navigationShell.currentIndex,
              onTap: _openTab,
            )
          : Padding(
              padding: EdgeInsets.only(left: barWidth),
              child: const MiniPlayerDock(),
            ),
    );
  }
}

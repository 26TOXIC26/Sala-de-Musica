import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../shared/widgets/app_bottom_bar.dart';

/// The frame around the 4 tabs: the page of the open tab, and the bottom bar.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.navigationShell});

  /// It knows which tab is open (`currentIndex`), it shows the page of that
  /// tab (it is a widget), and it can open another tab (`goBranch`).
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // The page goes down behind the bottom bar, so the blur of the bar has
      // something to blur.
      extendBody: true,
      body: navigationShell,
      bottomNavigationBar: AppBottomBar(
        currentIndex: navigationShell.currentIndex,
        onTap: (index) {
          navigationShell.goBranch(
            index,
            // A tap on the tab that is already open goes back to the first
            // page of that tab.
            initialLocation: index == navigationShell.currentIndex,
          );
        },
      ),
    );
  }
}

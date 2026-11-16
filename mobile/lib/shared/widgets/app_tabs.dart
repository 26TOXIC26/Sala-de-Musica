/// One of the 4 tabs of the app: its name and its icon.
///
/// The bottom bar of a phone ([AppBottomBar]) and the side bar of a wide window
/// ([AppSideNavigation]) show the same tabs, in the same order.
class AppTab {
  const AppTab({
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

/// The 4 tabs, in the order of the bars: Home, Events, Playlists, Profile.
/// The number of a tab in this list is its branch in the router.
const List<AppTab> appTabs = [
  AppTab(
    label: 'Home',
    icon: 'assets/icons/nav_home.svg',
    iconWidth: 16,
    iconHeight: 18,
  ),
  AppTab(
    label: 'Events',
    icon: 'assets/icons/nav_events.svg',
    iconWidth: 18,
    iconHeight: 20,
  ),
  AppTab(
    label: 'Playlists',
    icon: 'assets/icons/nav_playlists.svg',
    iconWidth: 19,
    iconHeight: 14,
  ),
  AppTab(
    label: 'Profile',
    icon: 'assets/icons/nav_profile.svg',
    iconWidth: 16,
    iconHeight: 16,
  ),
];

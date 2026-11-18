class AppTab {
  const AppTab({
    required this.label,
    required this.icon,
    required this.iconWidth,
    required this.iconHeight,
  });

  final String label;

  final String icon;

  final double iconWidth;
  final double iconHeight;
}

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

import 'package:flutter/material.dart';

import '../../features/profile/my_avatar.dart';
import 'notification_bell_button.dart';
import 'theme_toggle_button.dart';

/// The action buttons at the right of the header:
/// Theme button (dark/light), Notification bell, and user avatar.
class HeaderActions extends StatelessWidget {
  const HeaderActions({
    super.key,
    this.showTheme = true,
    this.showBell = true,
    this.showAvatar = true,
  });

  final bool showTheme;
  final bool showBell;
  final bool showAvatar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showTheme) ...[
          const ThemeToggleButton(),
          const SizedBox(width: 6),
        ],
        if (showBell) ...[
          const NotificationBellButton(),
          if (showAvatar) const SizedBox(width: 6),
        ],
        if (showAvatar) const MyAvatar(),
      ],
    );
  }
}

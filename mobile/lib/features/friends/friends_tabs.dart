import 'package:flutter/widgets.dart';

import '../../shared/widgets/app_tab_bar.dart';
import 'friends_layout.dart';

class FriendsTabs extends StatelessWidget {
  const FriendsTabs({
    super.key,
    required this.selected,
    required this.friendsCount,
    this.requestsCount,
    this.onSelected,
    this.wide = false,
  });

  final int selected;

  final int friendsCount;

  final int? requestsCount;

  final ValueChanged<int>? onSelected;

  final bool wide;

  @override
  Widget build(BuildContext context) {
    final requests = requestsCount ?? 0;
    return FriendsBarWidth(
      wide: wide,
      child: AppTabBar(
        labels: [
          'Friends $friendsCount',
          requests > 0 ? 'Requests $requests' : 'Requests',
          'Sent',
          'Find people',
        ],
        selectedIndex: selected,
        onSelected: onSelected,
      ),
    );
  }
}

import 'package:flutter/widgets.dart';

import '../../shared/widgets/app_tab_bar.dart';
import 'friends_layout.dart';

/// The 4 tabs of the Friends page: *Friends 12*, *Requests 2*, *Sent*, *Find
/// people*. The number of the tab *Friends* is the number of friends; the tab
/// *Requests* has a number only when somebody waits for an answer.
///
/// On a [wide] page the tabs keep about the width of a phone, on the left
/// ([FriendsLayout.barMaxWidth]).
class FriendsTabs extends StatelessWidget {
  const FriendsTabs({
    super.key,
    required this.selected,
    required this.friendsCount,
    this.requestsCount,
    this.onSelected,
    this.wide = false,
  });

  /// The number of the tab that is open (0 to 3).
  final int selected;

  final int friendsCount;

  /// The number of requests that wait, or `null` / 0 for no number.
  final int? requestsCount;

  /// What happens when the user taps a tab (it gets the number of the tab).
  final ValueChanged<int>? onSelected;

  /// `true` on a wide window (bonus VI.1).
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

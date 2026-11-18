import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/person_row.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';

/// The inside of the Friends page: the tabs, the search box, and the friends (or
/// the empty state when there are none).
///
/// Figma: "Music Room — Friends" (`17:48989`) and "Music Room — Friends (empty)"
/// (`17:49185`), 350 wide. The parts are 20 apart (56 before the empty state, which
/// has its own 44 above); the rows are 12 apart.
///
/// The tab *Friends* is the open one. The other tabs and the button of the empty
/// state send the user to the page of the tab ([onTabSelected], [onFindPeople]).
///
/// The search box filters the friends by name as the user types (the case does not
/// matter, and the spaces around the text do not count). Figma has no look for a
/// search that finds nobody: the app says it in one muted line under the box.
///
/// On a [wide] window (bonus VI.1) the friends go in columns, and the tabs, the box
/// and the empty state keep about the width of a phone (see [FriendsLayout]).
class FriendsView extends StatefulWidget {
  const FriendsView({
    super.key,
    required this.friends,
    required this.friendsCount,
    this.requestsCount,
    required this.onFindPeople,
    this.onTabSelected,
    this.onOpenPerson,
    this.wide = false,
  });

  /// The friends to show, in this order.
  final List<Person> friends;

  /// The number in the tab *Friends 12*.
  final int friendsCount;

  /// The number in the tab *Requests 2*, or `null` when the app does not know it
  /// (the tab then says only *Requests*).
  final int? requestsCount;

  /// The button *Find people* of the empty state.
  final VoidCallback onFindPeople;

  /// What happens when the user taps another tab (it gets the number of the tab).
  final ValueChanged<int>? onTabSelected;

  /// What happens when the user taps a friend (it opens the profile of the friend).
  final ValueChanged<Person>? onOpenPerson;

  /// `true` on a wide window.
  final bool wide;

  @override
  State<FriendsView> createState() => _FriendsViewState();
}

class _FriendsViewState extends State<FriendsView> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The friends whose name has the text of the search box.
  List<Person> get _shown {
    final wanted = _search.text.trim().toLowerCase();
    if (wanted.isEmpty) return widget.friends;
    return [
      for (final friend in widget.friends)
        if (friend.name.toLowerCase().contains(wanted)) friend,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final requests = widget.requestsCount;
    final shown = _shown;
    final wide = widget.wide;
    final empty = EmptyState(
      iconAsset: 'assets/icons/users_40.svg',
      title: 'No friends yet',
      message: 'Find people who like the same music.',
      actionLabel: 'Find people',
      onAction: widget.onFindPeople,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FriendsTabs(
          selected: 0,
          friendsCount: widget.friendsCount,
          requestsCount: requests,
          onSelected: widget.onTabSelected,
          wide: wide,
        ),
        if (widget.friends.isEmpty) ...[
          const SizedBox(height: 56),
          if (wide)
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: FriendsLayout.emptyMaxWidth,
                ),
                child: empty,
              ),
            )
          else
            empty,
        ] else ...[
          const SizedBox(height: 20),
          FriendsBarWidth(
            wide: wide,
            child: AppTextField(
              controller: _search,
              hintText: 'Search friends',
              leadingIconAsset: 'assets/icons/search.svg',
              clearable: true,
              textInputAction: TextInputAction.search,
              autocorrect: false,
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(height: 20),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No friends match your search.',
                textAlign: TextAlign.center,
                style: AppText.body14.copyWith(color: AppColors.textMuted),
              ),
            ),
          FriendsGrid(
            children: [
              for (final friend in shown)
                PersonRow(
                  name: friend.name,
                  image: _pictureOf(friend),
                  premium: friend.premium,
                  onTap: widget.onOpenPerson == null
                      ? null
                      : () => widget.onOpenPerson!(friend),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

ImageProvider? _pictureOf(Person person) {
  final url = person.avatarUrl;
  return url == null ? null : NetworkImage(url);
}

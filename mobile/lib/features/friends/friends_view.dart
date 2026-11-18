import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/person_row.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';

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

  final List<Person> friends;

  final int friendsCount;

  final int? requestsCount;

  final VoidCallback onFindPeople;

  final ValueChanged<int>? onTabSelected;

  final ValueChanged<Person>? onOpenPerson;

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

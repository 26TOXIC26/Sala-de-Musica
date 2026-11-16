import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/friendship.dart';
import '../../data/person.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';
import 'request_card.dart';

/// The tab *Sent* of the Friends page: the requests that the user sent and that
/// nobody answered yet. It has the look of the tab *Requests* (the same cards,
/// without the buttons). Figma has no frame for it.
///
/// On a [wide] window (bonus VI.1) the cards go in columns and the tabs keep about
/// the width of a phone (see [FriendsLayout]).
class SentView extends StatelessWidget {
  const SentView({
    super.key,
    required this.sent,
    required this.friendsCount,
    this.requestsCount,
    this.onTabSelected,
    this.onOpenPerson,
    this.now,
    this.wide = false,
  });

  /// The requests that wait for the answer of the other person.
  final List<Friendship> sent;

  final int friendsCount;

  /// The number of requests that wait for the user (the number of the tab
  /// *Requests*).
  final int? requestsCount;

  final ValueChanged<int>? onTabSelected;

  /// What happens when the user taps a card (it opens the profile of the person).
  final ValueChanged<Person>? onOpenPerson;

  /// The time to count from for *2h ago* (the time of now when it is `null`).
  final DateTime? now;

  /// `true` on a wide window.
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final time = now ?? DateTime.now();
    final count = sent.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FriendsTabs(
          selected: 2,
          friendsCount: friendsCount,
          requestsCount: requestsCount,
          onSelected: onTabSelected,
          wide: wide,
        ),
        const SizedBox(height: 24),
        Text(switch (count) {
          0 => 'You have no request that waits for an answer.',
          1 => '1 person has not answered yet.',
          _ => '$count people have not answered yet.',
        }, style: AppText.body14.copyWith(color: AppColors.textSoft)),
        if (count > 0) const SizedBox(height: 24),
        FriendsGrid(
          children: [
            for (final request in sent)
              RequestCard(
                person: request.person,
                subtitle: _subtitle(request, time),
                onTap: onOpenPerson == null
                    ? null
                    : () => onOpenPerson!(request.person),
              ),
          ],
        ),
      ],
    );
  }

  String _subtitle(Friendship request, DateTime now) {
    final ago = timeAgo(request.createdAt, now: now);
    return ago.isEmpty ? 'Sent' : 'Sent $ago';
  }
}

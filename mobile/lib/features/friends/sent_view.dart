import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/friendship.dart';
import '../../data/person.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';
import 'request_card.dart';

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

  final List<Friendship> sent;

  final int friendsCount;

  final int? requestsCount;

  final ValueChanged<int>? onTabSelected;

  final ValueChanged<Person>? onOpenPerson;

  final DateTime? now;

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

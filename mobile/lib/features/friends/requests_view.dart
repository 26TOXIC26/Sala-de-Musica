import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/format/time_ago.dart';
import '../../data/friendship.dart';
import '../../data/person.dart';
import '../../shared/widgets/small_pill_button.dart';
import 'friends_layout.dart';
import 'friends_tabs.dart';
import 'request_card.dart';

class RequestsView extends StatefulWidget {
  const RequestsView({
    super.key,
    required this.requests,
    required this.friendsCount,
    required this.onAccept,
    required this.onReject,
    this.onTabSelected,
    this.onOpenPerson,
    this.now,
    this.wide = false,
  });

  final List<Friendship> requests;

  final int friendsCount;

  final Future<void> Function(Friendship request) onAccept;
  final Future<void> Function(Friendship request) onReject;

  final ValueChanged<int>? onTabSelected;

  final ValueChanged<Person>? onOpenPerson;

  final DateTime? now;

  final bool wide;

  @override
  State<RequestsView> createState() => _RequestsViewState();
}

class _RequestsViewState extends State<RequestsView> {
  final Set<String> _busy = {};

  Future<void> _answer(
    Friendship request,
    Future<void> Function(Friendship request) send,
  ) async {
    if (_busy.contains(request.id)) return;
    setState(() => _busy.add(request.id));
    try {
      await send(request);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(ApiException.from(error).message)),
        );
      }
    }
    if (mounted) setState(() => _busy.remove(request.id));
  }

  @override
  Widget build(BuildContext context) {
    final now = widget.now ?? DateTime.now();
    final count = widget.requests.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FriendsTabs(
          selected: 1,
          friendsCount: widget.friendsCount,
          requestsCount: count,
          onSelected: widget.onTabSelected,
          wide: widget.wide,
        ),
        const SizedBox(height: 24),
        Text(switch (count) {
          0 => 'You have no friend requests.',
          1 => '1 person wants to be your friend.',
          _ => '$count people want to be your friend.',
        }, style: AppText.body14.copyWith(color: AppColors.textSoft)),
        if (count > 0) const SizedBox(height: 24),
        FriendsGrid(
          children: [
            for (final request in widget.requests) _card(request, now),
          ],
        ),
      ],
    );
  }

  Widget _card(Friendship request, DateTime now) {
    final waiting = _busy.contains(request.id);
    return RequestCard(
      person: request.person,
      subtitle: timeAgo(request.createdAt, now: now),
      onTap: widget.onOpenPerson == null
          ? null
          : () => widget.onOpenPerson!(request.person),
      actions: Row(
        children: [
          SmallPillButton(
            label: 'Accept',
            kind: SmallPillKind.primary,
            onPressed: waiting ? null : () => _answer(request, widget.onAccept),
          ),
          const SizedBox(width: 8),
          SmallPillButton(
            label: 'Reject',
            kind: SmallPillKind.chip,
            onPressed: waiting ? null : () => _answer(request, widget.onReject),
          ),
        ],
      ),
    );
  }
}

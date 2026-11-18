import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../data/events_repository.dart';
import '../../data/friends_controller.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../profile/my_profile_button.dart';
import 'invite_friends_view.dart';

Future<int?> showInviteFriendsSheet(
  BuildContext context, {
  required String eventId,
  required bool isPrivate,
}) {
  return showAppBottomSheet<int>(
    context: context,
    topGap: 100,
    builder: (context) =>
        InviteFriendsHost(eventId: eventId, isPrivate: isPrivate),
  );
}

class InviteFriendsHost extends ConsumerStatefulWidget {
  const InviteFriendsHost({
    super.key,
    required this.eventId,
    required this.isPrivate,
  });

  final String eventId;

  final bool isPrivate;

  @override
  ConsumerState<InviteFriendsHost> createState() => _InviteFriendsHostState();
}

class _InviteFriendsHostState extends ConsumerState<InviteFriendsHost> {
  final _box = TextEditingController();

  final Set<String> _selected = {};

  String _query = '';

  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _box.dispose();
    super.dispose();
  }

  void _toggle(Person person) {
    if (_busy) return;
    setState(() {
      _problem = null;
      if (!_selected.remove(person.id)) _selected.add(person.id);
    });
  }

  Future<void> _send() async {
    if (_busy || _selected.isEmpty) return;
    final repository = ref.read(eventsRepositoryProvider);
    final ids = _selected.toList();
    setState(() {
      _busy = true;
      _problem = null;
    });
    var sent = 0;
    try {
      for (final id in ids) {
        await repository.invite(widget.eventId, id);
        sent++;
        if (!mounted) return;
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = ApiException.from(error).message;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(sent);
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);
    final all = friends.value?.friends ?? const <Person>[];
    final wanted = _query.toLowerCase();
    final shown = wanted.isEmpty
        ? all
        : [
            for (final person in all)
              if (person.name.toLowerCase().contains(wanted)) person,
          ];
    final phase = friends.hasValue
        ? InviteListPhase.ready
        : (friends.hasError ? InviteListPhase.error : InviteListPhase.loading);
    return AppBottomSheet(
      title: 'Invite friends',
      minHeight: 744,
      trailing: MyProfileButton(onPressed: () => context.go(AppRoutes.profile)),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      footer: InviteFriendsFooter(
        selectedCount: _selected.length,
        isBusy: _busy,
        onSend: _send,
      ),
      child: InviteFriendsBody(
        intro: widget.isPrivate
            ? 'Only invited friends can see and vote in this private room.'
            : 'Only invited friends can vote in this room.',
        controller: _box,
        phase: phase,
        friends: shown,
        totalFriends: all.length,
        selectedIds: _selected,
        errorMessage: friends.hasError
            ? ApiException.from(friends.error!).message
            : null,
        problemMessage: _problem,
        query: _query,
        onChanged: (text) => setState(() => _query = text.trim()),
        onToggle: _toggle,
        onRetry: () => ref.read(friendsProvider.notifier).reload(),
      ),
    );
  }
}

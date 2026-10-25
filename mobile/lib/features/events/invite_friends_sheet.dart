import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../data/events_repository.dart';
import '../../data/friends_controller.dart';
import '../../data/person.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_top_bar.dart';
import 'invite_friends_view.dart';

/// Opens the sheet *Invite friends* over the live room and waits until the user closes it.
/// Gives the number of friends that were invited, or `null` when the sheet was closed
/// without sending anything.
///
/// ```dart
/// final invited = await showInviteFriendsSheet(
///   context,
///   eventId: event.id,
///   isPrivate: !event.isPublic,
/// );
/// ```
Future<int?> showInviteFriendsSheet(
  BuildContext context, {
  required String eventId,
  required bool isPrivate,
}) {
  return showAppBottomSheet<int>(
    context: context,
    // 100 pixels of the page stay visible above the sheet (Figma).
    topGap: 100,
    builder: (context) =>
        InviteFriendsHost(eventId: eventId, isPrivate: isPrivate),
  );
}

/// The sheet *Invite friends* (Figma `17:49787`): the friends of the user with a check
/// circle each, a search box, and the button *Send invites (n)* that stays at the bottom.
///
/// - The friends come from [friendsProvider] (the same list as the Friends tab): while it
///   loads, a spinner; if it fails, the error banner with *Try again*; no friend at all
///   says *No friends yet*.
/// - A tap on a row chooses the friend, a second tap takes the choice back. The search
///   only hides rows: a friend that was chosen stays chosen (and counted) when the search
///   hides them.
/// - *Send invites* calls `POST events/{id}/invite/` for each chosen friend, one after the
///   other, and closes the sheet with the number of invitations when all went well. If the
///   backend says no (for example *Only the event host can send invites.*), the sentence is
///   in a red banner at the top, the choices stay, and the button can be pressed again: an
///   invitation that was sent already is not added twice by the backend.
class InviteFriendsHost extends ConsumerStatefulWidget {
  const InviteFriendsHost({
    super.key,
    required this.eventId,
    required this.isPrivate,
  });

  final String eventId;

  /// `true`: a private room. `false`: a public room where only invited people vote.
  final bool isPrivate;

  @override
  ConsumerState<InviteFriendsHost> createState() => _InviteFriendsHostState();
}

class _InviteFriendsHostState extends ConsumerState<InviteFriendsHost> {
  final _box = TextEditingController();

  /// The ids of the chosen friends, in the order of the taps.
  final Set<String> _selected = {};

  /// What was written in the search box, without the spaces at the ends.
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
        // The sheet was closed while the invitations were on their way: stop.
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
      // Figma: the sheet is 744 high at least.
      minHeight: 744,
      trailing: TopBarProfileButton(
        onPressed: () => context.go(AppRoutes.profile),
      ),
      // Figma: 12 above the first part, 20 at the sides; the button has its own space.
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

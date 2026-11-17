import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../core/api/api_exception.dart';
import '../../data/friends_controller.dart';
import '../../data/person.dart';
import '../../data/playlist.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_member.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_segmented_control.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/premium_banner.dart';
import '../events/invite_friends_view.dart';

/// Opens the sheet *Invite friends* over the Members page of a playlist and waits until the
/// user closes it. Gives the number of friends that were added, or `null` when the sheet was
/// closed without adding anybody.
///
/// ```dart
/// final added = await showPlaylistInviteSheet(context, playlistId: playlist.id);
/// ```
Future<int?> showPlaylistInviteSheet(
  BuildContext context, {
  required String playlistId,
}) {
  return showAppBottomSheet<int>(
    context: context,
    // 100 pixels of the page stay visible above the sheet (Figma).
    topGap: 100,
    builder: (context) => PlaylistInviteHost(playlistId: playlistId),
  );
}

/// The sheet *Invite friends* of a playlist (Figma `17:49856`, the sheet `17:53462`): the sheet
/// of a room (`InviteFriendsHost`) with the choice *Editor* | *Viewer* on top, and the button
/// *Add collaborators (n)* that stays at the bottom.
///
/// - **The role** (*Editor* is open at first) is the same for every friend that is chosen in
///   one go: the sentence under the choice says what each role can do.
/// - The friends come from [friendsProvider]. **A friend who is in the playlist already is not
///   in the list**: the same call would change their role, and a role is changed on the
///   Members page, where the owner sees what they do. When all the friends are in, the list
///   says *Everybody is in*.
/// - A tap on a row chooses the friend, a second tap takes the choice back. The search only
///   hides rows: a friend that was chosen stays chosen (and counted) when the search hides
///   them.
/// - *Add collaborators* calls `POST playlists/{id}/members/` for each chosen friend, one after
///   the other ([PlaylistDetailController.invite]), and closes the sheet with the number of
///   friends when all went well. If the backend says no (a refusal, no network), the sentence
///   is in a red banner at the top and the sheet stays; the friends that were added before the
///   problem are in the playlist now, so they leave the list and the count, and the button can
///   be pressed again for the others.
/// - While the calls are on their way the choices do nothing and the sheet cannot be closed
///   with the dimmed page or the back button.
class PlaylistInviteHost extends ConsumerStatefulWidget {
  const PlaylistInviteHost({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<PlaylistInviteHost> createState() => _PlaylistInviteHostState();
}

class _PlaylistInviteHostState extends ConsumerState<PlaylistInviteHost> {
  final _box = TextEditingController();

  /// The ids of the chosen friends, in the order of the taps.
  final Set<String> _selected = {};

  /// What was written in the search box, without the spaces at the ends.
  String _query = '';

  PlaylistRole _role = PlaylistRole.editor;
  bool _busy = false;
  String? _problem;

  /// `true` when that problem is *Premium only* (bonus VI.3: only a Premium user can make a friend
  /// an editor): the banner then offers *Switch to Premium*, and the same friends are added again
  /// when it worked.
  bool _premiumNeeded = false;

  /// The friends of the last try, for that second try.
  List<String> _lastIds = const [];

  @override
  void dispose() {
    _box.dispose();
    super.dispose();
  }

  void _toggle(Person person) {
    setState(() {
      _problem = null;
      _premiumNeeded = false;
      if (!_selected.remove(person.id)) _selected.add(person.id);
    });
  }

  void _chooseRole(int index) {
    setState(() {
      _problem = null;
      _premiumNeeded = false;
      _role = index == 0 ? PlaylistRole.editor : PlaylistRole.viewer;
    });
  }

  Future<void> _send(List<String> ids) async {
    final controller = ref.read(
      playlistDetailProvider(widget.playlistId).notifier,
    );
    _lastIds = ids;
    setState(() {
      _busy = true;
      _problem = null;
      _premiumNeeded = false;
    });
    final int added;
    try {
      added = await controller.invite(ids, _role);
    } catch (error) {
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _busy = false;
        _problem = problem.message;
        _premiumNeeded = problem.premiumRequired;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(added);
  }

  @override
  Widget build(BuildContext context) {
    final friends = ref.watch(friendsProvider);
    final detail = ref.watch(playlistDetailProvider(widget.playlistId)).value;
    final inside = {
      for (final member in detail?.members ?? const <PlaylistMember>[])
        member.userId,
    };
    final everybody = friends.value?.friends ?? const <Person>[];
    final all = [
      for (final person in everybody)
        if (!inside.contains(person.id)) person,
    ];
    // A friend who was added before a problem is in the playlist now: no more chosen.
    final chosen = [
      for (final id in _selected)
        if (all.any((person) => person.id == id)) id,
    ];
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
    final allAreIn = everybody.isNotEmpty && all.isEmpty;
    return PopScope(
      canPop: !_busy,
      child: AppBottomSheet(
        title: 'Invite friends',
        // Figma: the sheet is 744 high at least.
        minHeight: 744,
        trailing: TopBarProfileButton(
          onPressed: () => context.go(AppRoutes.profile),
        ),
        // Figma: 12 above the first part, 20 at the sides; the button has its own space.
        contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        footer: InviteFriendsFooter(
          selectedCount: chosen.length,
          label: 'Add collaborators',
          idleText: 'Select the friends to add.',
          isBusy: _busy,
          onSend: () => _send(chosen),
        ),
        child: InviteFriendsBody(
          intro:
              'Editors can add, remove and reorder tracks. '
              'Viewers can only listen.',
          leading: AppSegmentedControl(
            labels: const ['Editor', 'Viewer'],
            selectedIndex: _role == PlaylistRole.editor ? 0 : 1,
            onSelected: _busy ? null : _chooseRole,
          ),
          emptyTitle: allAreIn ? 'Everybody is in' : 'No friends yet',
          emptyMessage: allAreIn
              ? 'All your friends are in this playlist already.'
              : 'Add friends in the Friends tab, then invite them here.',
          controller: _box,
          phase: phase,
          friends: shown,
          totalFriends: all.length,
          selectedIds: _selected,
          errorMessage: friends.hasError
              ? ApiException.from(friends.error!).message
              : null,
          problemMessage: _problem,
          problemBanner: _premiumNeeded && _problem != null
              ? PremiumBanner(
                  message: _problem!,
                  // The user is on Premium now: the same friends are added again.
                  onSwitched: () => _send(_lastIds),
                )
              : null,
          query: _query,
          onChanged: (text) => setState(() => _query = text.trim()),
          onToggle: _busy ? null : _toggle,
          onRetry: () => ref.read(friendsProvider.notifier).reload(),
        ),
      ),
    );
  }
}

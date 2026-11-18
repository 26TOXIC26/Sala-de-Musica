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
import '../../shared/widgets/premium_banner.dart';
import '../events/invite_friends_view.dart';
import '../profile/my_profile_button.dart';

Future<int?> showPlaylistInviteSheet(
  BuildContext context, {
  required String playlistId,
}) {
  return showAppBottomSheet<int>(
    context: context,
    topGap: 100,
    builder: (context) => PlaylistInviteHost(playlistId: playlistId),
  );
}

class PlaylistInviteHost extends ConsumerStatefulWidget {
  const PlaylistInviteHost({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<PlaylistInviteHost> createState() => _PlaylistInviteHostState();
}

class _PlaylistInviteHostState extends ConsumerState<PlaylistInviteHost> {
  final _box = TextEditingController();

  final Set<String> _selected = {};

  String _query = '';

  PlaylistRole _role = PlaylistRole.editor;
  bool _busy = false;
  String? _problem;

  bool _premiumNeeded = false;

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
        minHeight: 744,
        trailing: MyProfileButton(
          onPressed: () => context.go(AppRoutes.profile),
        ),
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/status_pill.dart';
import '../events/event_cover_placeholder.dart';
import 'member_row.dart';
import 'playlist_invite_sheet.dart';
import 'playlist_text.dart';

/// The Members page of a playlist (`/playlists/<id>/members`): who is in it and with which
/// role, and for the owner the way to change a role or to take somebody out.
///
/// Figma: "Music Room — Playlist members" (`17:50042`), a page **outside of the tabs** (no
/// bottom bar; its top bar has the arrow back, *MUSIC ROOM* and *Collaborators*, and the
/// profile button). From the top, 20 at the sides and 24 between the parts: the summary card
/// (the cover of 64, the title, and the pills *Private* and *Only invited can edit*), the
/// button *Invite a friend*, the line *5 MEMBERS* (cyan, tracking 0.8), and a card for each
/// person, 12 apart. The editor opens it with the button *N Members* and *Collaborator
/// Settings*.
///
/// - **The people are the ones of the editor** ([playlistDetailProvider]): a change here shows
///   in the faces of the editor and in the Library at once. A page that is opened by its
///   address loads them.
/// - Only the **owner** has the three dots, on every person but the owner. *Make viewer* (an
///   editor) or *Make editor* (a viewer) changes the role (`PATCH`), *Remove from playlist*
///   takes the person out (`DELETE`). One menu is open at a time; it opens under its row.
/// - The row of the user says *(You)* after the name.
/// - *Invite a friend* (the owner only, like the dots) opens the sheet *Invite friends*
///   ([showPlaylistInviteSheet]); the friends that it adds show in the list at once, and a
///   green line under the button says how many (*Dismiss* takes it away).
/// - A problem (a refusal, no network) shows in a red banner under the button *Invite a
///   friend*, with *Dismiss*; the people stay as they were. A new action takes the green line
///   and the red banner away.
class PlaylistMembersPage extends ConsumerStatefulWidget {
  const PlaylistMembersPage({super.key, required this.playlistId});

  final String playlistId;

  @override
  ConsumerState<PlaylistMembersPage> createState() =>
      _PlaylistMembersPageState();
}

class _PlaylistMembersPageState extends ConsumerState<PlaylistMembersPage> {
  /// The id of the person whose menu is open, or `null`.
  String? _menuOf;

  /// The people for whom a call is on its way: a second tap on them does nothing.
  final Set<String> _busy = {};

  /// The sentence of the last problem, for the red banner.
  String? _problem;

  /// What the last invitation did (*Added 2 collaborators.*), for the green line.
  String? _notice;

  PlaylistDetailController get _controller =>
      ref.read(playlistDetailProvider(widget.playlistId).notifier);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.playlistEditorFor(widget.playlistId));
    }
  }

  /// Runs [call] for [member], and tells the problem if there is one.
  Future<void> _run(PlaylistMember member, Future<void> Function() call) async {
    if (_busy.contains(member.userId)) return;
    setState(() {
      _menuOf = null;
      _problem = null;
      _notice = null;
      _busy.add(member.userId);
    });
    try {
      await call();
    } catch (error) {
      if (!mounted) return;
      setState(() => _problem = ApiException.from(error).message);
    } finally {
      if (mounted) setState(() => _busy.remove(member.userId));
    }
  }

  /// *Invite a friend*: the sheet opens; when friends were added, the green line says how
  /// many.
  Future<void> _invite() async {
    setState(() {
      _menuOf = null;
      _problem = null;
      _notice = null;
    });
    final added = await showPlaylistInviteSheet(
      context,
      playlistId: widget.playlistId,
    );
    if (added == null || !mounted) return;
    setState(() {
      _notice = added == 1
          ? 'Added 1 collaborator.'
          : 'Added $added collaborators.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(playlistDetailProvider(widget.playlistId));
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: 'Collaborators',
              onBack: _back,
              trailing: TopBarProfileButton(
                onPressed: () => context.go(AppRoutes.profile),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                // Figma: 20 above and at the sides, 32 under.
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                child: detail.when(
                  data: _content,
                  loading: () => const Padding(
                    padding: EdgeInsets.only(top: 56),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentCyan,
                        semanticsLabel: 'Loading the people',
                      ),
                    ),
                  ),
                  error: (error, stackTrace) => AppBanner(
                    kind: AppBannerKind.error,
                    message: ApiException.from(error).message,
                    linkLabel: 'Try again',
                    onLinkPressed: _controller.reload,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(PlaylistDetail data) {
    final playlist = data.playlist;
    final members = data.members;
    final myId = ref.watch(myProfileProvider).value?.id;
    final iAmOwner = playlist.isMine;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SummaryCard(playlist: playlist),
        // Only the owner may invite: the backend refuses the others.
        if (iAmOwner) ...[
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'Invite a friend',
            iconAsset: 'assets/icons/user_round_plus.svg',
            onPressed: _invite,
          ),
        ],
        if (_notice != null) ...[
          const SizedBox(height: 24),
          AppBanner(
            kind: AppBannerKind.success,
            message: _notice!,
            linkLabel: 'Dismiss',
            onLinkPressed: () => setState(() => _notice = null),
          ),
        ],
        if (_problem != null) ...[
          const SizedBox(height: 24),
          AppBanner(
            kind: AppBannerKind.error,
            message: _problem!,
            linkLabel: 'Dismiss',
            onLinkPressed: () => setState(() => _problem = null),
          ),
        ],
        const SizedBox(height: 24),
        Text(
          members.length == 1 ? '1 MEMBER' : '${members.length} MEMBERS',
          style: AppText.body12Medium.copyWith(
            color: AppColors.accentCyan,
            height: 18 / 12,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 24),
        for (var i = 0; i < members.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _row(members[i], myId: myId, iAmOwner: iAmOwner),
        ],
      ],
    );
  }

  Widget _row(
    PlaylistMember member, {
    required String? myId,
    required bool iAmOwner,
  }) {
    final isMe = myId != null && member.userId == myId;
    final canChange = iAmOwner && member.role != PlaylistRole.owner;
    final avatar = avatarImage(member.avatarUrl);
    final open = _menuOf == member.userId;
    return MemberRow(
      key: ValueKey(member.userId),
      name: isMe ? '${member.name} (You)' : member.name,
      role: member.role,
      avatar: avatar,
      userId: member.userId,
      menuOpen: open,
      onMore: canChange && !_busy.contains(member.userId)
          ? () => setState(() => _menuOf = open ? null : member.userId)
          : null,
      onChangeRole: () => _run(
        member,
        () => _controller.changeRole(
          member.userId,
          member.role == PlaylistRole.editor
              ? PlaylistRole.viewer
              : PlaylistRole.editor,
        ),
      ),
      onRemove: () =>
          _run(member, () => _controller.removeMember(member.userId)),
    );
  }
}

/// The cover when the playlist has no picture: the music note on the dark square.
const _noPicture = EventCoverPlaceholder(noteHeight: 24);

/// The card at the top: the cover (64), the title, and the pills of the rules.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.playlist});

  final Playlist playlist;

  @override
  Widget build(BuildContext context) {
    final cover = playlistCover(playlist);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.card,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    // A picture that cannot be loaded shows the note, like no picture.
                    child: cover == null
                        ? _noPicture
                        : Image(
                            image: cover,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                _noPicture,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    playlist.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.title18.copyWith(
                      height: 28 / 18,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (playlist.isPublic)
                  const StatusPill(
                    text: 'Public',
                    background: AppColors.surfaceChip,
                    color: AppColors.textSoft,
                  )
                else
                  StatusPill(
                    text: 'Private',
                    background: AppColors.surfaceWarningTint,
                    color: AppColors.statusWarning,
                    leading: const StatusPillIcon(
                      'assets/icons/lock_keyhole_12.svg',
                      AppColors.statusWarning,
                    ),
                  ),
                if (playlist.requiresLicense)
                  StatusPill(
                    text: 'Only invited can edit',
                    background: AppColors.surfaceTealTint,
                    color: AppColors.actionPrimary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

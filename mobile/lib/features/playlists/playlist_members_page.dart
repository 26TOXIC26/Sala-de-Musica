import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_member.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/premium_banner.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/primary_button.dart';
import '../../shared/widgets/responsive_layout.dart';
import '../../shared/widgets/status_pill.dart';
import '../events/event_cover_placeholder.dart';
import '../profile/my_profile_button.dart';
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
///
/// **A wider window** (bonus VI.1, see [_MembersLayout]) keeps the column in the middle; a
/// big window puts the playlist on the left and the people on the right.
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

  /// `true` when that problem is *Premium only* (bonus VI.3: making a viewer an editor): the banner
  /// then offers *Switch to Premium* and the same call is made again when it worked.
  bool _premiumNeeded = false;

  /// The last call that was refused for Premium, to make again.
  Future<void> Function()? _again;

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
      _premiumNeeded = false;
      _notice = null;
      _busy.add(member.userId);
    });
    try {
      await call();
    } catch (error) {
      if (!mounted) return;
      final problem = ApiException.from(error);
      setState(() {
        _problem = problem.message;
        _premiumNeeded = problem.premiumRequired;
        _again = problem.premiumRequired ? () => _run(member, call) : null;
      });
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
      _premiumNeeded = false;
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
    // The user, for *(You)*. It is watched here: `ref.watch` belongs to `build`, not to the
    // builder of the layout below.
    final myId = ref.watch(myProfileProvider).value?.id;
    return Scaffold(
      body: SafeArea(
        // The width of the window chooses the layout (this page is outside of the tabs).
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = _MembersLayout.of(constraints.maxWidth);
            return Column(
              children: [
                AppTopBar(
                  title: 'Collaborators',
                  onBack: _back,
                  trailing: MyProfileButton(
                    onPressed: () => context.go(AppRoutes.profile),
                  ),
                  contentMaxWidth: layout.maxWidth,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    // Figma: 20 above and at the sides, 32 under.
                    padding: EdgeInsets.fromLTRB(
                      layout.side,
                      20,
                      layout.side,
                      32,
                    ),
                    child: detail.when(
                      data: (data) => _content(data, layout, myId),
                      loading: () => const Padding(
                        padding: EdgeInsets.only(top: 56),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading the people',
                          ),
                        ),
                      ),
                      error: (error, stackTrace) => _narrow(
                        layout,
                        AppBanner(
                          kind: AppBannerKind.error,
                          message: ApiException.from(error).message,
                          linkLabel: 'Try again',
                          onLinkPressed: _controller.reload,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// [child] as wide as the one column of a tablet, in the middle: a banner alone does not
  /// stretch over the two columns of a big window. On a phone it is only [child].
  Widget _narrow(_MembersLayout layout, Widget child) {
    if (!layout.twoColumns) return child;
    return ContentWidth(maxWidth: _MembersLayout.columnMaxWidth, child: child);
  }

  /// The page of the playlist [data], for the user [myId].
  Widget _content(PlaylistDetail data, _MembersLayout layout, String? myId) {
    final playlist = data.playlist;
    final members = data.members;
    final iAmOwner = playlist.isMine;
    // The playlist and what the owner does with it.
    final about = [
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
        if (_premiumNeeded)
          PremiumBanner(
            message: _problem!,
            // The user is on Premium now: the same change is made again.
            onSwitched: () => _again?.call(),
          )
        else
          AppBanner(
            kind: AppBannerKind.error,
            message: _problem!,
            linkLabel: 'Dismiss',
            onLinkPressed: () => setState(() => _problem = null),
          ),
      ],
    ];
    // The people.
    final people = [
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
    ];
    if (!layout.twoColumns) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [...about, const SizedBox(height: 24), ...people],
      );
    }
    // A big window: the playlist on the left, the people on the right, both from the top.
    // (Not a grid of people: the menu of a person opens under the row and makes it higher.)
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: _MembersLayout.aboutWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: about,
          ),
        ),
        const SizedBox(width: AppLayout.columnGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: people,
          ),
        ),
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
      premium: member.premium,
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

/// How the Members page uses the width of the window (bonus VI.1).
///
/// - **A phone** (under 600): the Figma frame, as it was: 20 at the sides.
/// - **A tablet** (600 to 839): the same column in the middle, at most [columnMaxWidth]
///   wide.
/// - **A big window** (840 and more): two columns in the middle, at most [twoColumnsMaxWidth]
///   wide together: the playlist and the button *Invite a friend* on the left
///   ([aboutWidth]), the people on the right. They scroll together, also on a low window.
class _MembersLayout {
  const _MembersLayout._({
    required this.side,
    this.maxWidth,
    this.twoColumns = false,
  });

  /// The layout of a window [width] pixels wide.
  factory _MembersLayout.of(double width) {
    final size = WindowSize.forWidth(width);
    if (size.isCompact) {
      // The 20 of Figma.
      return _MembersLayout._(side: AppLayout.pagePadding(size));
    }
    if (!size.atLeast(WindowSize.expanded)) {
      return _MembersLayout._(
        side: AppLayout.sideInset(width, maxWidth: columnMaxWidth),
        maxWidth: columnMaxWidth,
      );
    }
    return _MembersLayout._(
      side: AppLayout.sideInset(width, maxWidth: twoColumnsMaxWidth),
      maxWidth: twoColumnsMaxWidth,
      twoColumns: true,
    );
  }

  /// The widest that the one column gets (a row of a person keeps its name near its role).
  static const double columnMaxWidth = 600;

  /// The widest that the two columns get together.
  static const double twoColumnsMaxWidth = 1040;

  /// The width of the left column of two.
  static const double aboutWidth = 360;

  /// The space at the sides of the content.
  final double side;

  /// The width of the content for the top bar, or `null` (a phone: the 20 of Figma).
  final double? maxWidth;

  /// `true`: the playlist on the left, the people on the right.
  final bool twoColumns;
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
                        : AppImage(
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

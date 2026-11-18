import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/playlist.dart';
import '../../core/realtime/socket_link.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_link.dart';
import '../../shared/widgets/app_avatar.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';
import 'editor_command_bar.dart';
import 'editor_conflict_card.dart';
import 'editor_header_card.dart';
import 'editor_queue_heading.dart';
import 'editor_sync_banner.dart';
import 'editor_text.dart';
import 'editor_track_row.dart';
import 'playlist_settings_sheet.dart';
import 'playlist_text.dart';
import 'remove_track_sheet.dart';

/// The editor of one playlist (`/playlists/<id>`): the header card, the list of songs with
/// their handles, and the two big buttons. It is a page **inside** the Playlists tab (the
/// bottom bar stays).
///
/// Figma: the frame "Collaborative Playlist Editor" (`1:2`). **The playlist is the real one**
/// (`GET playlists/{id}/` and `GET playlists/{id}/members/`, see [playlistDetailProvider]):
/// the title, the cover (the first song that has one), who made it, the number and the length
/// of the songs, the faces of the people (the first letters of their names), the songs in the
/// order of the backend and who added each. While it loads the page shows a spinner; a problem
/// (no network, a playlist that is not there) shows a banner with *Try again*. A playlist
/// with no song says so.
///
/// **Not drawn, because the backend or the app has nothing for them yet:** *Sara is editing*,
/// the pending sync, the notes on two songs, and the album. The card *Order Conflict Resolved*
/// is drawn with the words of the app (see [EditorConflictCard]). The bar under the header card
/// tells the state of the live link (see [EditorSyncBanner] and [playlistLinkProvider]): while it
/// is live, what the others do shows by itself.
/// **What works:** *Add Track* (the search sheet, then the song goes to the end of the list),
/// the three dots of a song (the sheet *Remove song*) and the handle of a song (hold it and
/// drag: the row moves at once), for the users who may change the songs (see `canChange`
/// below). The owner changes the title, the description and the two rules with the gear of the
/// header card (the sheet *Playlist settings*). A move is saved (`PUT playlists/{id}/reorder/`
/// with the version that the phone has seen): the row stays where it was dropped, and goes
/// back if the backend refuses. When somebody else saved a move first (409) the list is loaded
/// again and the card *Order Conflict Resolved* shows. *N Members* and *Collaborator Settings*
/// open the Members page. Sharing does nothing yet.
///
/// **A wider page** (bonus VI.1, see [_EditorLayout]) keeps the column in the middle; a big
/// window shows two panes: the playlist with its buttons on the left, the songs on the right.
class PlaylistEditorPage extends ConsumerWidget {
  const PlaylistEditorPage({super.key, required this.playlistId});

  /// The id of the playlist in the address.
  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(playlistDetailProvider(playlistId));
    // The live link lives as long as the page: it opens when the playlist is loaded.
    final link = ref.watch(playlistLinkProvider(playlistId));
    // What the rows need. They are watched here: `ref.watch` belongs to `build`, not to the
    // builder of the layout below.
    final now = ref.watch(clockProvider)();
    final myId = ref.watch(myProfileProvider).value?.id;
    final player = ref.watch(playerControllerProvider);
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it, and
      // keeps its own space at the end.
      bottom: false,
      // The width of the page (the window minus the side bar of the tabs) and the height of
      // the window choose the layout.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = _EditorLayout.of(
            constraints.maxWidth,
            windowHeight: MediaQuery.sizeOf(context).height,
          );
          final side = layout.side;
          return Column(
            children: [
              AppHeader(
                title: 'Playlists',
                trailing: const MyAvatar(),
                contentMaxWidth: layout.headerMaxWidth,
              ),
              Expanded(
                child: detail.when(
                  data: (data) {
                    final parts = _parts(
                      context,
                      ref,
                      data,
                      link,
                      now: now,
                      myId: myId,
                      player: player,
                    );
                    return layout.twoPanes
                        ? _twoPanes(context, parts, layout)
                        : _scrollView(context, _column(parts, side));
                  },
                  loading: () => _scrollView(context, [
                    _padded(
                      side,
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accentCyan,
                            semanticsLabel: 'Loading playlist',
                          ),
                        ),
                      ),
                    ),
                  ]),
                  error: (error, stackTrace) => _scrollView(context, [
                    _padded(
                      side,
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: AppBanner(
                          kind: AppBannerKind.error,
                          message: ApiException.from(error).message,
                          linkLabel: 'Try again',
                          onLinkPressed: ref
                              .read(playlistDetailProvider(playlistId).notifier)
                              .reload,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// The scroll view of the page (or of the songs, in two panes), with the space at its
  /// end.
  ///
  /// A list of slivers, not a column in a scroll view: the songs are a
  /// `SliverReorderableList`, which scrolls the page by itself when a song is dragged to the
  /// edge of the screen.
  Widget _scrollView(BuildContext context, List<Widget> slivers) {
    return CustomScrollView(
      slivers: [
        ...slivers,
        SliverToBoxAdapter(
          child: SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
        ),
      ],
    );
  }

  /// A part of the page with [side] at the sides.
  Widget _padded(double side, Widget child) {
    return SliverPadding(
      padding: EdgeInsets.symmetric(horizontal: side),
      sliver: SliverToBoxAdapter(child: child),
    );
  }

  /// The parts one under the other, with [side] at the sides: the Figma frame (20 on a
  /// phone). The notices come after the songs, and the two big buttons at the end.
  List<Widget> _column(_EditorParts parts, double side) {
    final songs = parts.songs;
    return [
      _padded(
        side,
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            parts.headerCard,
            const SizedBox(height: 8),
            parts.syncBanner,
            const SizedBox(height: 16),
            parts.queueHeading,
            const SizedBox(height: 4),
            if (songs == null) const _NoSongs(),
          ],
        ),
      ),
      if (songs != null)
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: side),
          sliver: songs,
        ),
      if (parts.problem != null) _padded(side, parts.problem!),
      if (parts.conflict != null) _padded(side, parts.conflict!),
      _padded(
        side,
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: parts.commandBar,
        ),
      ),
    ];
  }

  /// A big window: the playlist on the left and its songs on the right, each in a scroll
  /// view of its own, together at most [AppLayout.wideMaxWidth] wide in the middle of the
  /// page.
  ///
  /// The left pane has the card, the bar of the live link, the two big buttons right under
  /// it (so *Add Track* is in sight however long the list is) and the notices. The right
  /// pane is the list of the songs with its heading: the same `SliverReorderableList` as on a
  /// phone, alone in its scroll view, so it scrolls by itself at the edges of the pane.
  Widget _twoPanes(
    BuildContext context,
    _EditorParts parts,
    _EditorLayout layout,
  ) {
    final side = layout.side;
    final songs = parts.songs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: side + layout.paneWidth,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              side,
              16,
              0,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                parts.headerCard,
                const SizedBox(height: 8),
                parts.syncBanner,
                const SizedBox(height: 16),
                parts.commandBar,
                ?parts.problem,
                ?parts.conflict,
              ],
            ),
          ),
        ),
        Expanded(
          // The space between the panes belongs to the songs: the wheel of the mouse
          // scrolls them there too.
          child: _scrollView(context, [
            SliverPadding(
              padding: EdgeInsets.fromLTRB(AppLayout.columnGap, 16, side, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    parts.queueHeading,
                    const SizedBox(height: 4),
                    if (songs == null)
                      const _NoSongs(
                        message:
                            'Add the first song with the button Add Track.',
                      ),
                  ],
                ),
              ),
            ),
            if (songs != null)
              SliverPadding(
                padding: EdgeInsets.only(
                  left: AppLayout.columnGap,
                  right: side,
                ),
                sliver: songs,
              ),
          ]),
        ),
      ],
    );
  }

  /// The parts of the page for the playlist [data]; [_column] or [_twoPanes] places them.
  /// [now] is the time, [myId] the id of the user and [player] what the player does.
  _EditorParts _parts(
    BuildContext context,
    WidgetRef ref,
    PlaylistDetail data,
    RoomLinkStatus link, {
    required DateTime now,
    required String? myId,
    required PlayerState player,
  }) {
    final playlist = data.playlist;
    final members = data.members;
    // Can the user change the songs? With the license only the creator and the editors can;
    // with no license everybody who sees the playlist can (the same rule as the backend).
    final canChange = playlist.canEdit || !playlist.requiresLicense;
    final tracks = playlist.tracks;
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    final playerController = ref.read(playerControllerProvider.notifier);
    final playlistTracks = [for (final t in tracks) t.toTrack()];
    final isPlaylistActive =
        playlistTracks.isNotEmpty &&
        playlistTracks.any((t) => t.id == player.track?.id);
    final isPlaylistPlaying =
        isPlaylistActive && player.status == PlayStatus.playing;

    Widget row(int i) {
      final track = tracks[i];
      final song = playlistTracks[i];
      final isCurrentSong = player.track?.id == song.id;
      final isPlayingSong =
          isCurrentSong && player.status == PlayStatus.playing;
      final added = addedByParts(track, now: now, myId: myId);
      return Padding(
        // The key lets the list follow a row when it moves.
        key: ValueKey(track.id),
        padding: EdgeInsets.only(bottom: i < tracks.length - 1 ? 4 : 0),
        child: EditorTrackRow(
          title: track.title,
          artist: track.artist,
          lengthText: trackLengthText(track),
          // A song added offline says that it waits for the server (bonus VI.4).
          addedText: track.isPending
              ? 'Waiting to sync'
              : addedByText(track, now: now, myId: myId),
          addedName: track.isPending ? null : added?.name,
          addedAfter: added?.after ?? '',
          // The songs of the user have no link (*Added by You*).
          addedById: track.addedById == myId ? null : track.addedById,
          isRecent: !track.isPending && isRecentlyAdded(track, now),
          cover: _cover(track),
          showMore: canChange,
          onMore: () => _removeTrack(context, ref, track),
          showGrip: canChange,
          dragIndex: canChange ? i : null,
          onTap: () {
            // The queue follows the playlist while it plays: a song that somebody moves, adds or removes
            // changes what comes next (`PlayerController.followQueue`).
            playerController.playTrack(
              song,
              queue: playlistTracks,
              index: i,
              playlistId: playlistId,
            );
          },
          isPlaying: isPlayingSong,
          isCurrent: isCurrentSong,
        ),
      );
    }

    return _EditorParts(
      headerCard: EditorHeaderCard(
        title: playlist.title,
        isPublic: playlist.isPublic,
        curatorName: playlist.creatorName,
        curatorId: playlist.creatorId,
        tracksText: tracksCountText(playlist.tracksCount),
        durationText: playlist.totalSeconds > 0
            ? longDurationText(playlist.totalSeconds)
            : null,
        cover: playlistCover(playlist),
        initials: [for (final member in members.take(4)) member.initial],
        // The pictures of the same people: a collaborator who has one shows it in place of the letter.
        pictures: [
          for (final member in members.take(4)) avatarImage(member.avatarUrl),
        ],
        premiums: [for (final member in members.take(4)) member.premium],
        moreCount: members.length > 4 ? members.length - 4 : 0,
        membersText: membersButtonText(members.length),
        onMembers: () => _openMembers(context, playlist),
        // Only the owner changes the settings (the backend refuses the others, 5.17).
        showSettings: playlist.isMine,
        onSettings: () => showPlaylistSettingsSheet(
          context,
          playlist: playlist,
          onSave: controller.saveSettings,
        ),
        onPlay: tracks.isEmpty
            ? null
            : () {
                if (isPlaylistActive) {
                  if (player.status == PlayStatus.playing) {
                    playerController.pause();
                  } else {
                    playerController.resume();
                  }
                } else {
                  playerController.playQueue(
                    playlistTracks,
                    startIndex: 0,
                    playlistId: playlistId,
                  );
                }
              },
        isPlaying: isPlaylistPlaying,
      ),
      syncBanner: EditorSyncBanner(status: link),
      queueHeading: EditorQueueHeading(
        hint: canChange ? 'Press & drag handles to reorder' : '',
      ),
      songs: tracks.isEmpty
          ? null
          : canChange
          ? SliverReorderableList(
              itemCount: tracks.length,
              itemBuilder: (context, i) => row(i),
              onReorderStart: controller.dragStarted,
              onReorderEnd: controller.dragEnded,
              onReorderItem: controller.move,
              proxyDecorator: _liftedRow,
            )
          : SliverList.builder(
              itemCount: tracks.length,
              itemBuilder: (context, i) => row(i),
            ),
      problem: data.problem == null
          ? null
          : _Revealed(
              key: ValueKey('problem ${data.problem}'),
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: AppBanner(
                  kind: AppBannerKind.error,
                  message: data.problem!,
                  linkLabel: 'Dismiss',
                  onLinkPressed: controller.dismissProblem,
                ),
              ),
            ),
      conflict: data.conflictAt == null
          ? null
          : _Revealed(
              key: ValueKey('conflict ${data.conflictAt}'),
              child: Padding(
                padding: const EdgeInsets.only(top: 16),
                child: EditorConflictCard(
                  timeText: timeAgo(data.conflictAt, now: now),
                  onAcknowledge: controller.acknowledgeConflict,
                ),
              ),
            ),
      commandBar: EditorCommandBar(
        onCollaborators: () => _openMembers(context, playlist),
        showAddTrack: canChange,
        onAddTrack: () => _addTrack(context, ref, playlist),
      ),
    );
  }

  /// How the row that the user holds looks: the same card with the shadow of the floating
  /// buttons. It is drawn over the page, outside of the `Scaffold`, so it brings its own
  /// `Material` (the three dots need one).
  Widget _liftedRow(Widget child, int index, Animation<double> animation) {
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: AppShadows.floating,
        ),
        child: child,
      ),
    );
  }

  /// *N Members* and *Collaborator Settings*: the Members page opens over the editor.
  void _openMembers(BuildContext context, Playlist playlist) {
    context.push(AppRoutes.playlistMembersFor(playlist.id));
  }

  /// *Add Track*: the search sheet opens with this playlist as the target. A song that is
  /// chosen goes to the end of the list; the songs that are in the playlist already show as
  /// added.
  Future<void> _addTrack(
    BuildContext context,
    WidgetRef ref,
    Playlist playlist,
  ) {
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    return showTrackSearchSheet(
      context,
      targetName: playlist.title,
      addedIds: {for (final track in playlist.tracks) track.trackId},
      onAdd: (track) async {
        await controller.addTrack(track);
        return AddOutcome.added;
      },
    );
  }

  /// The three dots of a song: the sheet *Remove song* opens.
  Future<void> _removeTrack(
    BuildContext context,
    WidgetRef ref,
    PlaylistTrack track,
  ) {
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    return showRemoveTrackSheet(
      context,
      title: track.title,
      artist: track.artist,
      onRemove: () => controller.removeTrack(track.id),
    );
  }

  ImageProvider? _cover(PlaylistTrack track) {
    final url = track.artworkUrl;
    return url == null ? null : NetworkImage(url);
  }
}

/// The parts of the editor of a loaded playlist, before a layout places them (see
/// [_EditorLayout]).
class _EditorParts {
  const _EditorParts({
    required this.headerCard,
    required this.syncBanner,
    required this.queueHeading,
    required this.songs,
    required this.problem,
    required this.conflict,
    required this.commandBar,
  });

  final Widget headerCard;
  final Widget syncBanner;
  final Widget queueHeading;

  /// The list of the songs (a sliver), or `null` when the playlist has no song.
  final Widget? songs;

  /// The red banner of the last problem (16 of space above it), or `null`.
  final Widget? problem;

  /// The card *Order Conflict Resolved* (16 of space above it), or `null`.
  final Widget? conflict;

  /// The two big buttons.
  final Widget commandBar;
}

/// How the editor uses the room of its page (bonus VI.1).
///
/// - **A phone** (under 600): the Figma frame, as it was: one column, 20 at the sides.
/// - **A tablet, or a window lower than [AppLayout.shortHeight]** (a phone held sideways):
///   the same column in the middle of the page, at most [columnMaxWidth] wide.
/// - **A page of 840 or more on a window that is not low**: two panes ([twoPanes]), at most
///   [AppLayout.wideMaxWidth] wide together, in the middle of the page.
class _EditorLayout {
  const _EditorLayout._({
    required this.side,
    this.headerMaxWidth,
    this.twoPanes = false,
    this.paneWidth = 0,
  });

  /// The layout of a page [width] pixels wide, in a window [windowHeight] pixels high.
  factory _EditorLayout.of(double width, {required double windowHeight}) {
    final size = WindowSize.forWidth(width);
    if (size.isCompact) {
      // The 20 of Figma.
      return _EditorLayout._(side: AppLayout.pagePadding(size));
    }
    if (!size.atLeast(WindowSize.expanded) || AppLayout.isShort(windowHeight)) {
      return _EditorLayout._(
        side: AppLayout.sideInset(width, maxWidth: columnMaxWidth),
        headerMaxWidth: columnMaxWidth,
      );
    }
    final side = AppLayout.sideInset(width, maxWidth: AppLayout.wideMaxWidth);
    return _EditorLayout._(
      side: side,
      headerMaxWidth: AppLayout.wideMaxWidth,
      twoPanes: true,
      paneWidth: _detailsWidth(width - 2 * side),
    );
  }

  /// The widest that the one column gets: a song row stays easy to follow from its
  /// handle to its three dots.
  static const double columnMaxWidth = 640;

  /// The widths that the left pane of two can have, the widest first (the card of the playlist
  /// shows more of its title in a wider pane; 360 looks like a phone). The last one is
  /// always possible.
  static const List<double> detailsWidths = [480, 400, 360];

  /// The narrowest that the songs get beside a left pane that is not the narrowest: a song
  /// row keeps room for its name between the handle and the three dots.
  static const double minSongsWidth = 416;

  /// The width of the left pane when the two panes together are [content] pixels wide: the
  /// widest of [detailsWidths] that leaves [minSongsWidth] to the songs.
  static double _detailsWidth(double content) {
    for (final width in detailsWidths) {
      if (content - width - AppLayout.columnGap >= minSongsWidth) return width;
    }
    return detailsWidths.last;
  }

  /// The space at the sides of the page (a column, two panes, and the spinner or the banner
  /// of a problem while there is no playlist to show).
  final double side;

  /// The width of the content for the header, or `null` (a phone: the 20 of Figma).
  final double? headerMaxWidth;

  /// `true`: the playlist and its buttons on the left, the songs on the right.
  final bool twoPanes;

  /// The width of the left pane.
  final double paneWidth;
}

/// A part of the page that scrolls into view when it appears: a notice (the conflict card, a
/// problem) comes at the end of the list, where a user who is up in a long list would not
/// see it. Nothing happens when it is in view already.
class _Revealed extends StatefulWidget {
  const _Revealed({super.key, required this.child});

  final Widget child;

  @override
  State<_Revealed> createState() => _RevealedState();
}

class _RevealedState extends State<_Revealed> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// What the list says when the playlist has no song.
class _NoSongs extends StatelessWidget {
  const _NoSongs({this.message = 'Add the first song with the button below.'});

  /// The sentence under *No songs yet*: where the button *Add Track* is.
  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppShadows.subtle,
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No songs yet',
              textAlign: TextAlign.center,
              style: AppText.body14SemiBold.copyWith(
                height: 20 / 14,
                letterSpacing: 0.14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              message,
              textAlign: TextAlign.center,
              style: AppText.body12.copyWith(
                color: AppColors.textSoft,
                letterSpacing: 0.12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

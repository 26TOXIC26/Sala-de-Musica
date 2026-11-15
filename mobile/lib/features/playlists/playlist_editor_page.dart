import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../core/format/time_ago.dart';
import '../../data/my_profile_controller.dart';
import '../../data/player_controller.dart';
import '../../data/playlist.dart';
import '../../data/track.dart';
import '../../core/realtime/socket_link.dart';
import '../../data/playlist_detail_controller.dart';
import '../../data/playlist_link.dart';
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
class PlaylistEditorPage extends ConsumerWidget {
  const PlaylistEditorPage({super.key, required this.playlistId});

  /// The id of the playlist in the address.
  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(playlistDetailProvider(playlistId));
    // The live link lives as long as the page: it opens when the playlist is loaded.
    final link = ref.watch(playlistLinkProvider(playlistId));
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it, and
      // keeps its own space at the end.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Playlists', trailing: MyAvatar()),
          Expanded(
            // A list of slivers, not a column in a scroll view: the songs are a
            // `SliverReorderableList`, which scrolls the page by itself when a song is
            // dragged to the edge of the screen.
            child: CustomScrollView(
              slivers: [
                ...detail.when(
                  data: (data) => _content(context, ref, data, link),
                  loading: () => [
                    _padded(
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
                  ],
                  error: (error, stackTrace) => [
                    _padded(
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
                  ],
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 24 + MediaQuery.paddingOf(context).bottom,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// A part of the page with 20 at the sides.
  Widget _padded(Widget child) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverToBoxAdapter(child: child),
    );
  }

  List<Widget> _content(
    BuildContext context,
    WidgetRef ref,
    PlaylistDetail data,
    RoomLinkStatus link,
  ) {
    final playlist = data.playlist;
    final members = data.members;
    final now = ref.watch(clockProvider)();
    final myId = ref.watch(myProfileProvider).value?.id;
    // Can the user change the songs? With the license only the creator and the editors can;
    // with no license everybody who sees the playlist can (the same rule as the backend).
    final canChange = playlist.canEdit || !playlist.requiresLicense;
    final tracks = playlist.tracks;
    final controller = ref.read(playlistDetailProvider(playlistId).notifier);
    final player = ref.watch(playerControllerProvider);
    final playerController = ref.read(playerControllerProvider.notifier);
    final playlistTracks = [for (final t in tracks) t.toTrack()];
    final isPlaylistActive = playlistTracks.isNotEmpty &&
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
          addedText: addedByText(track, now: now, myId: myId),
          addedName: added?.name,
          addedAfter: added?.after ?? '',
          // The songs of the user have no link (*Added by You*).
          addedById: track.addedById == myId ? null : track.addedById,
          isRecent: isRecentlyAdded(track, now),
          cover: _cover(track),
          showMore: canChange,
          onMore: () => _removeTrack(context, ref, track),
          showGrip: canChange,
          dragIndex: canChange ? i : null,
          onTap: () {
            playerController.playTrack(song, queue: playlistTracks, index: i);
          },
          isPlaying: isPlayingSong,
          isCurrent: isCurrentSong,
        ),
      );
    }

    return [
      _padded(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 16),
            EditorHeaderCard(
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
                        );
                      }
                    },
              isPlaying: isPlaylistPlaying,
            ),
            const SizedBox(height: 8),
            EditorSyncBanner(status: link),
            const SizedBox(height: 16),
            EditorQueueHeading(
              hint: canChange ? 'Press & drag handles to reorder' : '',
            ),
            const SizedBox(height: 4),
            if (tracks.isEmpty) const _NoSongs(),
          ],
        ),
      ),
      if (tracks.isNotEmpty)
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: canChange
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
        ),
      if (data.problem != null)
        _padded(
          _Revealed(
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
        ),
      if (data.conflictAt != null)
        _padded(
          _Revealed(
            key: ValueKey('conflict ${data.conflictAt}'),
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: EditorConflictCard(
                timeText: timeAgo(data.conflictAt, now: now),
                onAcknowledge: controller.acknowledgeConflict,
              ),
            ),
          ),
        ),
      _padded(
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: EditorCommandBar(
            onCollaborators: () => _openMembers(context, playlist),
            showAddTrack: canChange,
            onAddTrack: () => _addTrack(context, ref, playlist),
          ),
        ),
      ),
    ];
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
  const _NoSongs();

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
              'Add the first song with the button below.',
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

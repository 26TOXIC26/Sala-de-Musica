import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_shadows.dart';
import '../../app/theme/app_text.dart';
import '../../core/api/api_exception.dart';
import '../../core/clock/clock.dart';
import '../../core/format/duration_text.dart';
import '../../data/my_profile_controller.dart';
import '../../data/playlist.dart';
import '../../data/playlist_detail_controller.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import '../search/track_search_host.dart';
import '../search/track_search_sheet.dart';
import 'editor_command_bar.dart';
import 'editor_header_card.dart';
import 'editor_queue_heading.dart';
import 'editor_text.dart';
import 'editor_track_row.dart';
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
/// **Not drawn, because the backend or the app has nothing for them yet:** the bar
/// *Real-time sync active* (it comes with the socket, 5.13), *Sara is editing*, the pending
/// sync, the notes on two songs, the album, and the card *Order Conflict Resolved* (5.12).
/// **What works:** *Add Track* (the search sheet, then the song goes to the end of the list)
/// and the three dots of a song (the sheet *Remove song*), for the users who may change the
/// songs (see `canChange` below). Dragging, sharing, the settings, the people and
/// *Collaborator Settings* do nothing yet (5.11 and after).
class PlaylistEditorPage extends ConsumerWidget {
  const PlaylistEditorPage({super.key, required this.playlistId});

  /// The id of the playlist in the address.
  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(playlistDetailProvider(playlistId));
    return SafeArea(
      // The bottom bar (see `MainShell`) is under the page: the page scrolls behind it, and
      // keeps its own space at the end.
      bottom: false,
      child: Column(
        children: [
          const AppHeader(title: 'Playlists', trailing: MyAvatar()),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                bottom: 24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: detail.when(
                  data: (data) => _content(context, ref, data),
                  loading: () => const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.accentCyan,
                        semanticsLabel: 'Loading playlist',
                      ),
                    ),
                  ),
                  error: (error, stackTrace) => Padding(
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(BuildContext context, WidgetRef ref, PlaylistDetail data) {
    final playlist = data.playlist;
    final members = data.members;
    final now = ref.watch(clockProvider)();
    final myId = ref.watch(myProfileProvider).value?.id;
    // Can the user move songs? With the license only the creator and the editors can; with no
    // license everybody who sees the playlist can (the same rule as the backend).
    final canChange = playlist.canEdit || !playlist.requiresLicense;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        EditorHeaderCard(
          title: playlist.title,
          isPublic: playlist.isPublic,
          curatorName: playlist.creatorName,
          tracksText: tracksCountText(playlist.tracksCount),
          durationText: playlist.totalSeconds > 0
              ? longDurationText(playlist.totalSeconds)
              : null,
          cover: playlistCover(playlist),
          initials: [for (final member in members.take(4)) member.initial],
          moreCount: members.length > 4 ? members.length - 4 : 0,
          membersText: membersButtonText(members.length),
        ),
        const SizedBox(height: 16),
        EditorQueueHeading(
          hint: canChange ? 'Press & drag handles to reorder' : '',
        ),
        const SizedBox(height: 4),
        if (playlist.tracks.isEmpty)
          const _NoSongs()
        else
          for (var i = 0; i < playlist.tracks.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            EditorTrackRow(
              title: playlist.tracks[i].title,
              artist: playlist.tracks[i].artist,
              lengthText: trackLengthText(playlist.tracks[i]),
              addedText: addedByText(playlist.tracks[i], now: now, myId: myId),
              isRecent: isRecentlyAdded(playlist.tracks[i], now),
              cover: _cover(playlist.tracks[i]),
              showMore: canChange,
              onMore: () => _removeTrack(context, ref, playlist.tracks[i]),
            ),
          ],
        const SizedBox(height: 24),
        EditorCommandBar(
          showAddTrack: canChange,
          onAddTrack: () => _addTrack(context, ref, playlist),
        ),
      ],
    );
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

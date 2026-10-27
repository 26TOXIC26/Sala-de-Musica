import 'package:flutter/material.dart';

import '../../shared/widgets/app_header.dart';
import '../profile/my_avatar.dart';
import 'editor_command_bar.dart';
import 'editor_header_card.dart';
import 'editor_queue_heading.dart';
import 'editor_sample.dart';
import 'editor_sync_banner.dart';
import 'editor_track_row.dart';

/// The editor of one playlist (`/playlists/<id>`): the header, the card of the playlist, the
/// bar *Real-time sync active*, the list of songs with their handles, and the two big
/// buttons. It is a page **inside** the Playlists tab (the bottom bar stays).
///
/// Figma: the frame "Collaborative Playlist Editor" (`1:2`). **This step (5.8) draws the
/// look** with the words and the pictures of Figma ([EditorSample]); [playlistId] is not used
/// yet, the real playlist comes in 5.9. **Not drawn, because the backend has nothing for
/// them:** *Sara is editing*, the bar *1 track pending sync*, the notes *Elena moved this up
/// from #6* and *Julian listening now*, the album of a song, and the card *Order Conflict
/// Resolved* (it comes with the order, in 5.12). Nothing can be tapped or dragged yet.
class PlaylistEditorPage extends StatelessWidget {
  const PlaylistEditorPage({super.key, required this.playlistId});

  /// The id of the playlist in the address.
  final String playlistId;

  @override
  Widget build(BuildContext context) {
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 16),
                    const EditorHeaderCard(
                      title: EditorSample.title,
                      isPublic: true,
                      curatorName: EditorSample.curator,
                      tracksText: EditorSample.tracksText,
                      durationText: EditorSample.durationText,
                      cover: EditorSample.cover,
                      initials: EditorSample.initials,
                      moreCount: EditorSample.moreCount,
                      membersText: EditorSample.membersText,
                    ),
                    const SizedBox(height: 8),
                    const EditorSyncBanner(),
                    const SizedBox(height: 16),
                    const EditorQueueHeading(),
                    const SizedBox(height: 4),
                    for (var i = 0; i < EditorSample.tracks.length; i++) ...[
                      if (i > 0) const SizedBox(height: 4),
                      EditorTrackRow(
                        title: EditorSample.tracks[i].title,
                        artist: EditorSample.tracks[i].artist,
                        lengthText: EditorSample.tracks[i].length,
                        addedText: EditorSample.tracks[i].added,
                        isRecent: EditorSample.tracks[i].isRecent,
                        cover: EditorSample.tracks[i].cover,
                      ),
                    ],
                    const SizedBox(height: 24),
                    const EditorCommandBar(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

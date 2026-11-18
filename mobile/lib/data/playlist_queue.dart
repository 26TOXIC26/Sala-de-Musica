import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'playlist_detail_controller.dart';
import 'playlist_link.dart';
import 'track.dart';

/// The songs of the playlist [playlistId] as the player plays them, in their order **now**, or `null`
/// while the playlist is not loaded (or cannot be).
///
/// The player listens to it while its queue comes from this playlist (see
/// `PlayerController.followQueue`), so the playlist can be played while it is modified: a song that
/// somebody moves, adds or removes (here or on another phone) changes the songs that come next. It also
/// keeps the **live link** of the playlist (its WebSocket) open as long as somebody listens, so the queue
/// follows the others even when the editor of the playlist is closed.
final playlistQueueProvider = Provider.autoDispose.family<List<Track>?, String>(
  (ref, playlistId) {
    // Open while the music of this playlist plays (nothing to read from it: the link puts every new
    // list of songs in the detail below).
    ref.listen(playlistLinkProvider(playlistId), (previous, next) {});
    final detail = ref.watch(playlistDetailProvider(playlistId)).value;
    if (detail == null) return null;
    return [for (final song in detail.playlist.tracks) song.toTrack()];
  },
);

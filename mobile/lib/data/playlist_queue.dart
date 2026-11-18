import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'playlist_detail_controller.dart';
import 'playlist_link.dart';
import 'track.dart';

final playlistQueueProvider = Provider.autoDispose.family<List<Track>?, String>(
  (ref, playlistId) {
    ref.listen(playlistLinkProvider(playlistId), (previous, next) {});
    final detail = ref.watch(playlistDetailProvider(playlistId)).value;
    if (detail == null) return null;
    return [for (final song in detail.playlist.tracks) song.toTrack()];
  },
);

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/player_controller.dart';
import '../../shared/widgets/mini_player.dart';

/// The mini player above the tab bar. It reads the one player of the app
/// ([playerControllerProvider]), so it shows the song that the track search
/// started, and the other way round.
///
/// It is on screen only while a song is loaded (playing, paused or being fetched).
/// It grows in from nothing, and the pages under it get the room through the bottom
/// padding of the shell.
///
/// A tap on the card opens Now Playing ([AppRoutes.player]); the round button plays and
/// pauses.
///
/// [padding] is the room around the card while it shows: on a phone the 4 pixels
/// between the card and the tabs; a wide window floats it above the bottom of the
/// page (`MiniPlayerDock`). With no song there is no room at all.
class MiniPlayerBar extends ConsumerWidget {
  const MiniPlayerBar({
    super.key,
    this.padding = const EdgeInsets.only(bottom: 4),
  });

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerControllerProvider);
    final track = player.track;

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      alignment: Alignment.bottomCenter,
      child: track == null
          ? const SizedBox.shrink()
          : Padding(
              padding: padding,
              child: MiniPlayer(
                title: track.title,
                artist: track.artist,
                artworkUrl: track.artworkUrl,
                progress: player.progress,
                isPlaying: player.status == PlayStatus.playing,
                isPreparing: player.status == PlayStatus.loading,
                // The song of a live room cannot be paused: the badge *LIVE* is where the button was.
                live: player.synced,
                onPlayPause: () =>
                    ref.read(playerControllerProvider.notifier).toggle(track),
                // The card opens Now Playing, on top of the tabs.
                onTap: () => context.push(AppRoutes.player),
              ),
            ),
    );
  }
}

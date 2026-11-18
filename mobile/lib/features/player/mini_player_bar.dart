import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/player_controller.dart';
import '../../shared/widgets/mini_player.dart';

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
                live: player.synced,
                onPlayPause: () =>
                    ref.read(playerControllerProvider.notifier).toggle(track),
                onTap: () => context.push(AppRoutes.player),
              ),
            ),
    );
  }
}

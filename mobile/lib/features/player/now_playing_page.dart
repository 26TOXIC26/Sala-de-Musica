import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../data/player_controller.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/responsive_layout.dart';
import 'now_playing_view.dart';
import 'up_next_card.dart';

class NowPlayingPage extends ConsumerWidget {
  const NowPlayingPage({super.key});

  static void close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerControllerProvider);
    final track = player.track;
    if (track == null) {
      return _NothingPlaying(problem: player.problem);
    }

    final controller = ref.read(playerControllerProvider.notifier);
    final hasQueue = player.queue.isNotEmpty;
    final nextTrack = player.nextTrack;
    return Scaffold(
      body: NowPlayingView(
        title: track.title,
        artist: track.artist,
        artworkUrl: track.artworkUrl,
        position: player.position,
        duration: player.duration,
        isPlaying: player.status == PlayStatus.playing,
        isPreparing: player.status == PlayStatus.loading,
        onClose: () => close(context),
        onProfile: () => context.go(AppRoutes.profile),
        live: player.synced,
        onPlayPause: () => controller.toggle(track),
        onSeek: player.synced ? null : controller.seek,
        onPrevious: hasQueue ? controller.previous : null,
        onNext: hasQueue ? controller.next : null,
        upNext: nextTrack == null
            ? null
            : NowPlayingNext(
                title: nextTrack.title,
                artist: nextTrack.artist,
                artworkUrl: nextTrack.artworkUrl,
                votes: 0,
                queueSize: player.queue.length - 1 - player.queueIndex,
              ),
      ),
    );
  }
}

class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying({required this.problem});

  final String? problem;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppTopBar(
              title: 'Now Playing',
              titleStyle: AppText.title18.copyWith(
                height: 24 / 18,
                letterSpacing: -0.09,
              ),
              backIconAsset: 'assets/icons/chevron_down.svg',
              backLabel: 'Close',
              onBack: () => NowPlayingPage.close(context),
              contentMaxWidth: AppLayout.formMaxWidth,
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ContentWidth(
                    maxWidth: AppLayout.formMaxWidth,
                    child: EmptyState(
                      iconAsset: 'assets/icons/music_note.svg',
                      title: 'Nothing is playing',
                      message:
                          problem ?? 'Start a preview from the track search.',
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

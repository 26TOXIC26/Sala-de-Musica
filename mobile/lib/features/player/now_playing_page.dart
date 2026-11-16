import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../app/theme/app_layout.dart';
import '../../app/theme/app_text.dart';
import '../../core/share/share_text.dart';
import '../../data/player_controller.dart';
import '../../shared/widgets/app_top_bar.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/responsive_layout.dart';
import 'now_playing_view.dart';
import 'up_next_card.dart';

/// The Now Playing page (`/player`): the song that the one player of the app holds,
/// full screen. The mini player opens it.
///
/// It reads [playerControllerProvider], so it shows the same song, the same place and
/// the same state as the mini player and the track search, and its buttons are the
/// same player's buttons:
///
/// - the big button plays, pauses, plays again (from the start after the end) or, while
///   the preview is fetched, cancels;
/// - a tap or a drag on the progress line moves inside the preview;
/// - *Share Session* opens the share sheet with a short text about the song;
/// - the arrow closes the page, and the profile button opens the Profile tab.
///
/// A song has no room, queue or playlist here yet, so only these parts are drawn (the
/// others come in Phase 4 and 5). With no song (the page was opened by its address, or
/// the preview was stopped or could not be played) the page says so.
class NowPlayingPage extends ConsumerWidget {
  const NowPlayingPage({super.key});

  /// Closes the page: back to where it came from, or Home when there is no such page
  /// (the page was opened by its address).
  static void close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  Future<void> _share(BuildContext context, WidgetRef ref) async {
    final track = ref.read(playerControllerProvider).track;
    if (track == null) return;
    // Read now: the page may be closed before the share sheet answers.
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(shareTextProvider)(
        songShareText(title: track.title, artist: track.artist),
      );
    } catch (error) {
      debugPrint('Share failed: $error');
      messenger.showSnackBar(
        const SnackBar(content: Text('The share sheet could not be opened.')),
      );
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
        onPlayPause: () => controller.toggle(track),
        onSeek: controller.seek,
        onShare: () => _share(context, ref),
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

/// What the page shows when no song is loaded: the header with the arrow, and a
/// sentence. On a wide window the sentence keeps the width of a form (bonus VI.1), and
/// the arrow stands at the edge of that column.
class _NothingPlaying extends StatelessWidget {
  const _NothingPlaying({required this.problem});

  /// The sentence of the last problem of a preview, or `null`.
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

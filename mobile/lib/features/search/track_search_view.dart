import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/player_controller.dart';
import '../../data/track.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/status_pill.dart';
import 'adding_to_pill.dart';
import 'track_row.dart';

/// What the track search shows under the search box.
enum TrackSearchPhase {
  /// The box is empty: the recent searches and a hint.
  start,

  /// The search is running: a spinner.
  loading,

  /// There are songs to show.
  results,

  /// The search found nothing.
  none,

  /// The search failed: the error banner with *Try again*.
  error,
}

/// The inside of the track search sheet: where the song will go, the search box,
/// and then the recent searches, the songs, or *No songs found*.
///
/// Figma: "Music Room — Search track" (`17:49452`), its start (`17:49571`), no
/// results (`17:49618`) and already queued (`17:49663`) frames, 350 wide. The
/// parts are 24 apart at the start and 20 apart in the other states; the songs
/// are 12 apart.
///
/// The view only draws what it is given: the text of the box is in [controller],
/// and the page that holds the view (`TrackSearchHost`) changes [phase], [tracks]
/// and the others when the user types.
///
/// Figma has no look for the wait and for a problem (see plan.md 4.6): the wait is
/// the cyan spinner of the other lists and a problem is the error banner with *Try
/// again*, like the Friends page.
class TrackSearchView extends StatelessWidget {
  const TrackSearchView({
    super.key,
    required this.targetName,
    required this.controller,
    required this.phase,
    this.query = '',
    this.recent = const [],
    this.tracks = const [],
    this.addedIds = const {},
    this.addingIds = const {},
    this.playingId,
    this.playStatus = PlayStatus.idle,
    this.errorMessage,
    this.problemMessage,
    this.showQueuedBanner = false,
    this.onChanged,
    this.onSubmitted,
    this.onRecentTap,
    this.onPlay,
    this.onAdd,
    this.onGoToQueue,
    this.onRetry,
  });

  /// The name of the event or of the playlist that gets the song.
  final String targetName;

  /// The text of the search box.
  final TextEditingController controller;

  final TrackSearchPhase phase;

  /// The text that was searched, for the sentence *No songs found for “…”*.
  final String query;

  /// The last searches of the user, newest first (the start shows them).
  final List<String> recent;

  /// The songs to show, in order.
  final List<Track> tracks;

  /// The ids of the songs that are in the queue already.
  final Set<String> addedIds;

  /// The ids of the songs that the backend is adding right now (their *Add* is
  /// pale).
  final Set<String> addingIds;

  /// The id of the song whose preview is loaded (it plays, loads or waits), or
  /// `null`. Only this row shows a pause icon or a spinner.
  final String? playingId;

  /// What the preview of [playingId] does.
  final PlayStatus playStatus;

  /// The sentence of the problem, for the phase [TrackSearchPhase.error].
  final String? errorMessage;

  /// A problem of *Add* or of a preview, told in a red banner at the top (a snack bar
  /// would be hidden: it belongs to the page under the sheet). `null`: no banner.
  /// The banner of a song that is in the queue already comes first.
  final String? problemMessage;

  /// `true`: a banner at the top says that a song is in the queue already.
  final bool showQueuedBanner;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  /// What happens when the user taps a recent search (it gets the text).
  final ValueChanged<String>? onRecentTap;

  /// What the play button of a song does. `null` makes every play button pale.
  final ValueChanged<Track>? onPlay;

  /// What *Add* does.
  final ValueChanged<Track>? onAdd;

  /// The link of the banner (*Go to the queue*).
  final VoidCallback? onGoToQueue;

  /// What *Try again* does, for the phase [TrackSearchPhase.error].
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final gap = SizedBox(height: phase == TrackSearchPhase.start ? 24 : 20);
    final parts = <Widget>[
      if (showQueuedBanner)
        AppBanner(
          kind: AppBannerKind.warning,
          message:
              'This track is already in the queue. You can upvote it instead.',
          linkLabel: 'Go to the queue',
          onLinkPressed: onGoToQueue,
        ),
      if (!showQueuedBanner && problemMessage != null)
        AppBanner(kind: AppBannerKind.error, message: problemMessage!),
      AddingToPill(name: targetName),
      AppTextField(
        controller: controller,
        hintText: 'Search artists or tracks',
        leadingIconAsset: 'assets/icons/search.svg',
        clearable: true,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      ),
      ..._body(),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < parts.length; index++) ...[
          if (index > 0) gap,
          parts[index],
        ],
      ],
    );
  }

  /// The parts under the search box, by phase.
  List<Widget> _body() {
    switch (phase) {
      case TrackSearchPhase.start:
        return [
          if (recent.isNotEmpty) ...[
            // Figma: Body/12/Medium with a line of 18, cyan.
            Text(
              'RECENT',
              style: AppText.body12Medium.copyWith(color: AppColors.accentCyan),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final text in recent)
                  _RecentChip(text: text, onTap: onRecentTap),
              ],
            ),
          ],
          Text(
            'Try an artist or a song name.',
            textAlign: TextAlign.center,
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ];
      case TrackSearchPhase.loading:
        return const [
          Padding(
            padding: EdgeInsets.only(top: 36),
            child: Center(
              child: CircularProgressIndicator(
                color: AppColors.accentCyan,
                semanticsLabel: 'Searching',
              ),
            ),
          ),
        ];
      case TrackSearchPhase.error:
        return [
          AppBanner(
            kind: AppBannerKind.error,
            message: errorMessage ?? 'Something went wrong.',
            linkLabel: 'Try again',
            onLinkPressed: onRetry,
          ),
        ];
      case TrackSearchPhase.results:
        return [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var index = 0; index < tracks.length; index++) ...[
                if (index > 0) const SizedBox(height: 12),
                TrackRow(
                  track: tracks[index],
                  isAdded: addedIds.contains(tracks[index].id),
                  isAdding: addingIds.contains(tracks[index].id),
                  isPlaying:
                      playingId == tracks[index].id &&
                      playStatus == PlayStatus.playing,
                  isPreparing:
                      playingId == tracks[index].id &&
                      playStatus == PlayStatus.loading,
                  // A song with no preview (Deezer has none for some) has a pale
                  // play button.
                  onPlay: onPlay == null || tracks[index].previewUrl == null
                      ? null
                      : () => onPlay!(tracks[index]),
                  onAdd: onAdd == null ? null : () => onAdd!(tracks[index]),
                ),
              ],
            ],
          ),
          Text(
            'Previews are 30 seconds long.',
            textAlign: TextAlign.center,
            style: AppText.body12.copyWith(color: AppColors.textSoft),
          ),
        ];
      case TrackSearchPhase.none:
        return [
          EmptyState(
            iconAsset: 'assets/icons/search_x_40.svg',
            title: 'No songs found for “$query”.',
            message: 'Try another name.',
          ),
        ];
    }
  }
}

/// A recent search: a small chip that fills the box when it is tapped.
class _RecentChip extends StatelessWidget {
  const _RecentChip({required this.text, required this.onTap});

  final String text;
  final ValueChanged<String>? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: onTap != null,
      label: text,
      excludeSemantics: true,
      onTap: onTap == null ? null : () => onTap!(text),
      child: MouseRegion(
        cursor: onTap == null
            ? SystemMouseCursors.basic
            : SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap == null ? null : () => onTap!(text),
          child: StatusPill(
            text: text,
            background: AppColors.surfaceChip,
            color: AppColors.textSoft,
          ),
        ),
      ),
    );
  }
}

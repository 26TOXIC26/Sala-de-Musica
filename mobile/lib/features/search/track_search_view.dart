import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../data/player_controller.dart';
import '../../data/track.dart';
import '../../shared/widgets/app_banner.dart';
import '../../shared/widgets/app_tappable.dart';
import '../../shared/widgets/app_text_field.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/status_pill.dart';
import 'adding_to_pill.dart';
import 'track_row.dart';

enum TrackSearchPhase { start, loading, results, none, error }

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

  final String targetName;

  final TextEditingController controller;

  final TrackSearchPhase phase;

  final String query;

  final List<String> recent;

  final List<Track> tracks;

  final Set<String> addedIds;

  final Set<String> addingIds;

  final String? playingId;

  final PlayStatus playStatus;

  final String? errorMessage;

  final String? problemMessage;

  final bool showQueuedBanner;

  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  final ValueChanged<String>? onRecentTap;

  final ValueChanged<Track>? onPlay;

  final ValueChanged<Track>? onAdd;

  final VoidCallback? onGoToQueue;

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

  List<Widget> _body() {
    switch (phase) {
      case TrackSearchPhase.start:
        return [
          if (recent.isNotEmpty) ...[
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
      child: AppTappable(
        onTap: onTap == null ? null : () => onTap!(text),
        borderRadius: BorderRadius.circular(999),
        child: StatusPill(
          text: text,
          background: AppColors.surfaceChip,
          color: AppColors.textSoft,
        ),
      ),
    );
  }
}

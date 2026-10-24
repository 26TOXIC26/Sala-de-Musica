import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/track.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_top_bar.dart';
import 'track_search_host.dart';

/// The frame of the track search: the sheet *Add a track* (Figma: the Bottom sheet
/// of `17:49452`, 744 high at least, with the profile button) around the [child],
/// which is a `TrackSearchView`.
///
/// A page opens the live search with [showTrackSearchSheet] (below).
class TrackSearchSheet extends StatelessWidget {
  const TrackSearchSheet({
    super.key,
    required this.child,
    required this.onProfile,
  });

  final Widget child;

  /// What the profile button of the top bar does.
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Add a track',
      // Figma: the sheet is 744 high at least (the screen minus 100).
      minHeight: 744,
      trailing: TopBarProfileButton(onPressed: onProfile),
      // Figma: 12 above the first part, 20 at the sides and 32 under.
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: child,
    );
  }
}

/// Opens the track search over the page and waits until the user closes it.
///
/// [targetName] is the name of the event or of the playlist that gets the song
/// (*Adding to: ...*). [onAdd] adds a song there and says what happened (see
/// [TrackSearchHost]). [addedIds] are the songs that are there already.
///
/// ```dart
/// await showTrackSearchSheet(
///   context,
///   targetName: event.name,
///   addedIds: queue.map((track) => track.id).toSet(),
///   onAdd: (track) => addToEvent(event.id, track),
/// );
/// ```
Future<void> showTrackSearchSheet(
  BuildContext context, {
  required String targetName,
  required Future<AddOutcome> Function(Track track) onAdd,
  Set<String> addedIds = const {},
  VoidCallback? onGoToQueue,
}) {
  return showAppBottomSheet<void>(
    context: context,
    // 100 pixels of the page stay visible above the sheet (Figma).
    topGap: 100,
    builder: (context) => TrackSearchSheet(
      onProfile: () => context.go(AppRoutes.profile),
      child: TrackSearchHost(
        targetName: targetName,
        onAdd: onAdd,
        addedIds: addedIds,
        onGoToQueue: onGoToQueue,
      ),
    ),
  );
}

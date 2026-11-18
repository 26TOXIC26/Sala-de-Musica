import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/router/app_routes.dart';
import '../../data/track.dart';
import '../../shared/widgets/app_bottom_sheet.dart';
import '../profile/my_profile_button.dart';
import 'track_search_host.dart';

class TrackSearchSheet extends StatelessWidget {
  const TrackSearchSheet({
    super.key,
    required this.child,
    required this.onProfile,
  });

  final Widget child;

  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Add a track',
      minHeight: 744,
      trailing: MyProfileButton(onPressed: onProfile),
      contentPadding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: child,
    );
  }
}

Future<void> showTrackSearchSheet(
  BuildContext context, {
  required String targetName,
  required Future<AddOutcome> Function(Track track) onAdd,
  Set<String> addedIds = const {},
  VoidCallback? onGoToQueue,
}) {
  return showAppBottomSheet<void>(
    context: context,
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

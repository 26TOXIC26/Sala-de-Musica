import 'package:flutter/material.dart';

import '../../shared/widgets/app_bottom_sheet.dart';
import '../../shared/widgets/app_top_bar.dart';

/// The frame of the track search: the sheet *Add a track* (Figma: the Bottom sheet
/// of `17:49452`, 744 high at least, with the profile button) around the [child],
/// which is a `TrackSearchView`.
///
/// Open it with `showAppBottomSheet`:
///
/// ```dart
/// showAppBottomSheet<void>(
///   context: context,
///   builder: (context) => TrackSearchSheet(
///     onProfile: () => context.go(AppRoutes.profile),
///     child: ...,
///   ),
/// );
/// ```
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

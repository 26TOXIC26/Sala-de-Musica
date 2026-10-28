import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The 3 numbers of the *Public Information* card: the rooms the user made, their public
/// playlists, and their friends.
///
/// Figma: the row of `1:1649`, as wide as the card (318): the text field color, corners of
/// 8, 8 inside, 3 columns of the same width, 4 apart; in each the number in the middle
/// (Inter Semi Bold 14, a line of 16, tracking 0.28) and 2 under it its name (Inter Medium
/// 12, a line of 16, tracking 0.24, soft). Figma's third number is *Followers*: the app has
/// no followers, it has friends, so the third number is *Friends*.
///
/// A number that is not known (its list is loading, or could not be read) is a dash.
class ProfileStatsRow extends StatelessWidget {
  const ProfileStatsRow({
    super.key,
    this.roomsHosted,
    this.sharedCrates,
    this.friends,
  });

  final int? roomsHosted;
  final int? sharedCrates;
  final int? friends;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceTextField,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          children: [
            Expanded(
              child: _Stat(value: roomsHosted, name: 'Rooms Hosted'),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _Stat(value: sharedCrates, name: 'Shared Crates'),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: _Stat(value: friends, name: 'Friends'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.name});

  final int? value;
  final String name;

  @override
  Widget build(BuildContext context) {
    final number = value;
    return Semantics(
      container: true,
      label: number == null ? '$name: not known yet' : '$name: $number',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            number == null ? '–' : '$number',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body14SemiBold.copyWith(
              height: 16 / 14,
              letterSpacing: 0.28,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.body12Medium.copyWith(
              height: 16 / 12,
              letterSpacing: 0.24,
              color: AppColors.textSoft,
            ),
          ),
        ],
      ),
    );
  }
}

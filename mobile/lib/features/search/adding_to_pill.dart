import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';

/// The line at the top of the track search: where the song will go (*Adding to:
/// Sunday Rooftop Session*).
///
/// Figma: a Pill as wide as the content (350): the chip color, round, 12 at the
/// sides and 8 above and under, a list-music icon of 16 in cyan, 8, and the text
/// (Body/12, line 18). It is 34 high.
class AddingToPill extends StatelessWidget {
  const AddingToPill({super.key, required this.name});

  /// The name of the event or of the playlist.
  final String name;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            SvgPicture.asset(
              'assets/icons/list_music_16.svg',
              width: 16,
              height: 16,
              colorFilter: const ColorFilter.mode(
                AppColors.accentCyan,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Adding to: $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.body12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

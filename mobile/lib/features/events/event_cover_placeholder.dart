import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';

/// What an event shows in place of a photo. The backend has no picture for an event,
/// so the card draws a dark tile with a muted music note in the middle.
///
/// [noteHeight] is the height of the note: the file is 9 x 13.5 (a ratio of 2 to 3),
/// so the width follows.
class EventCoverPlaceholder extends StatelessWidget {
  const EventCoverPlaceholder({super.key, required this.noteHeight});

  final double noteHeight;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceRaised,
      child: Center(
        child: SvgPicture.asset(
          'assets/icons/music_note_13.svg',
          width: noteHeight * 2 / 3,
          height: noteHeight,
          colorFilter: const ColorFilter.mode(
            AppColors.textMuted,
            BlendMode.srcIn,
          ),
        ),
      ),
    );
  }
}

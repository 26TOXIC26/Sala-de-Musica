import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../app/theme/app_colors.dart';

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

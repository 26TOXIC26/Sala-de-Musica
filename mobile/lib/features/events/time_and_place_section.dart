import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
import '../../core/format/event_time_text.dart';
import 'room_place_card.dart';
import 'room_section_heading.dart';
import 'room_time_tile.dart';

class TimeAndPlaceSection extends StatelessWidget {
  const TimeAndPlaceSection({
    super.key,
    required this.start,
    required this.end,
    required this.now,
    required this.placeTitle,
    required this.placeSubtitle,
    this.hasPlace = true,
    this.onStartTap,
    this.onEndTap,
    this.timeProblem,
    this.placeProblem,
    this.placeActionLabel,
    this.onPlaceAction,
    this.placeIsBusy = false,
  });

  final DateTime start;
  final DateTime end;

  final DateTime now;

  final String placeTitle;
  final String placeSubtitle;
  final bool hasPlace;

  final VoidCallback? onStartTap;
  final VoidCallback? onEndTap;

  final String? timeProblem;

  final String? placeProblem;

  final String? placeActionLabel;
  final VoidCallback? onPlaceAction;
  final bool placeIsBusy;

  static const double tilesSideBySideMinWidth = 300;

  @override
  Widget build(BuildContext context) {
    final startTile = RoomTimeTile(
      label: 'Starts',
      time: timeOfDayText(start),
      day: dayWordText(start, now: now),
      dayIsAccent: true,
      onTap: onStartTap,
    );
    final endTile = RoomTimeTile(
      label: 'Closes',
      time: timeOfDayText(end),
      day: closeDayText(start, end),
      onTap: onEndTap,
      hasProblem: timeProblem != null,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const RoomSectionHeading(
          iconAsset: 'assets/icons/schedule_17.svg',
          iconSize: Size.square(16.6667),
          title: 'Time & Spatial Anchor',
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < tilesSideBySideMinWidth) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [startTile, const SizedBox(height: 12), endTile],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: startTile),
                const SizedBox(width: 12),
                Expanded(child: endTile),
              ],
            );
          },
        ),
        if (timeProblem != null) ...[
          const SizedBox(height: 6),
          Text(
            timeProblem!,
            style: AppText.body12.copyWith(color: AppColors.textError),
          ),
        ],
        const SizedBox(height: 16),
        RoomPlaceCard(
          title: placeTitle,
          subtitle: placeSubtitle,
          hasPlace: hasPlace,
          errorText: placeProblem,
          actionLabel: placeActionLabel,
          onAction: onPlaceAction,
          isBusy: placeIsBusy,
        ),
      ],
    );
  }
}

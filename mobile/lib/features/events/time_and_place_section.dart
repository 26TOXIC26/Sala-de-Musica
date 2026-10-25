import 'package:flutter/material.dart';

import '../../core/format/event_time_text.dart';
import 'room_place_card.dart';
import 'room_section_heading.dart';
import 'room_time_tile.dart';

/// The second block of the Create Room form: the heading *Time & Spatial Anchor*, the
/// two tiles *Starts* and *Closes*, and the card of the place.
///
/// Figma: `1:1183`. The heading is 24 high; 16 under it the two tiles, 12 apart, each
/// as wide as the other; 16 under them the card of the place.
///
/// The tile *Starts* has a pill with the day counted from [now] (`Tonight`, `Today`,
/// `Tomorrow`, `Oct 30`); the tile *Closes* has the number of days after the start
/// (`+1 Day`), or no pill when it closes the same day.
///
/// **Not drawn:** the hardware and *Active Radar* of the place card (see
/// [RoomPlaceCard]). The radius slider of Figma is in the block of the voting rules.
class TimeAndPlaceSection extends StatelessWidget {
  const TimeAndPlaceSection({
    super.key,
    required this.start,
    required this.end,
    required this.now,
    required this.placeTitle,
    required this.placeSubtitle,
    this.hasPlace = true,
  });

  /// When the event starts and when it closes.
  final DateTime start;
  final DateTime end;

  /// The time now, for the word *Tonight*.
  final DateTime now;

  /// The card of the place (see [RoomPlaceCard]).
  final String placeTitle;
  final String placeSubtitle;
  final bool hasPlace;

  @override
  Widget build(BuildContext context) {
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
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: RoomTimeTile(
                label: 'Starts',
                time: timeOfDayText(start),
                day: dayWordText(start, now: now),
                dayIsAccent: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: RoomTimeTile(
                label: 'Closes',
                time: timeOfDayText(end),
                day: closeDayText(start, end),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        RoomPlaceCard(
          title: placeTitle,
          subtitle: placeSubtitle,
          hasPlace: hasPlace,
        ),
      ],
    );
  }
}

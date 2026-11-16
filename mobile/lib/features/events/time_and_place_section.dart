import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_text.dart';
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
///
/// The tiles open the pickers ([onStartTap], [onEndTap]) and the card has a button
/// (*Use my position*); a wrong time or a missing place shows its sentence.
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

  /// When the event starts and when it closes.
  final DateTime start;
  final DateTime end;

  /// The time now, for the word *Tonight*.
  final DateTime now;

  /// The card of the place (see [RoomPlaceCard]).
  final String placeTitle;
  final String placeSubtitle;
  final bool hasPlace;

  /// A tap on a tile (it opens the pickers). `null` means: the tile is only a text.
  final VoidCallback? onStartTap;
  final VoidCallback? onEndTap;

  /// What is wrong with the two times: the sentence under the tiles, and a line in the
  /// error color on the tile *Closes*. `null` means: nothing is wrong.
  final String? timeProblem;

  /// What is wrong with the place (see [RoomPlaceCard.errorText]).
  final String? placeProblem;

  /// The button of the place card (see [RoomPlaceCard.actionLabel]).
  final String? placeActionLabel;
  final VoidCallback? onPlaceAction;
  final bool placeIsBusy;

  /// The narrowest block that keeps the two tiles side by side. Only the narrowest
  /// phones (a 320 has 280 inside) are under it: they put the tiles one under the
  /// other, 12 apart, because side by side their hours would end with "…". A 360 or a
  /// 375 (320 and 335 inside) keep the tiles of Figma.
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
            // Body/12/Regular — 18, like the message under a text field.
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

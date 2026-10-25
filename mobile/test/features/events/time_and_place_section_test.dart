import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/room_place_card.dart';
import 'package:app/features/events/room_time_tile.dart';
import 'package:app/features/events/time_and_place_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The second block of the Create Room form (mini phase 4.7). The numbers come from the
// Figma frame "Music Room — Create Room" (`1:1098`), block `1:1183`: a heading of 24,
// 16, two tiles of 68 that are 12 apart, 16, the card of the place.

final _now = DateTime(2026, 10, 25, 20, 30);

Widget _section({DateTime? start, DateTime? end, bool hasPlace = false}) {
  return TimeAndPlaceSection(
    start: start ?? DateTime(2026, 10, 25, 21),
    end: end ?? DateTime(2026, 10, 26, 2),
    now: _now,
    placeTitle: 'No place yet',
    placeSubtitle: 'Add your position.',
    hasPlace: hasPlace,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the heading is 24 high with the cyan clock', (tester) async {
    await tester.pumpWidget(cardPage(_section()));

    final heading = tester.getRect(find.text('Time & Spatial Anchor'));
    expect(heading.top, 0);
    expect(heading.height, 24);
    expect(iconNamed('schedule_17.svg'), findsOneWidget);
    expectSize(tester, iconNamed('schedule_17.svg'), 16.6667, 16.6667);
  });

  testWidgets('the two tiles are 16 under the heading, 169 wide and 12 apart', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    final tiles = find.byType(RoomTimeTile);
    expect(tester.getRect(tiles.at(0)), const Rect.fromLTWH(0, 40, 169, 68));
    expect(tester.getRect(tiles.at(1)), const Rect.fromLTWH(181, 40, 169, 68));
  });

  testWidgets('the card of the place is 16 under the tiles', (tester) async {
    await tester.pumpWidget(cardPage(_section()));

    final card = tester.getRect(find.byType(RoomPlaceCard));
    expect(card.top, 40 + 68 + 16);
    expect(card.width, 350);
  });

  testWidgets('the section is as high as its parts: 24, 16, 68, 16, the card', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    expect(
      tester.getSize(find.byType(TimeAndPlaceSection)).height,
      24 + 16 + 68 + 16 + tester.getSize(find.byType(RoomPlaceCard)).height,
    );
  });

  testWidgets('Starts: the hour and the day counted from now; it is the accent '
      'pill', (tester) async {
    await tester.pumpWidget(cardPage(_section()));

    final tile = tester.widget<RoomTimeTile>(find.byType(RoomTimeTile).first);
    expect(tile.label, 'Starts');
    expect(tile.time, '9:00 PM');
    expect(tile.day, 'Tonight');
    expect(tile.dayIsAccent, isTrue);
  });

  testWidgets('Closes: the hour and the days after the start; not an accent', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_section()));

    final tile = tester.widget<RoomTimeTile>(find.byType(RoomTimeTile).last);
    expect(tile.label, 'Closes');
    expect(tile.time, '2:00 AM');
    expect(tile.day, '+1 Day');
    expect(tile.dayIsAccent, isFalse);
  });

  testWidgets('closing the same day: no pill on Closes', (tester) async {
    await tester.pumpWidget(
      cardPage(
        _section(
          start: DateTime(2026, 10, 25, 21),
          end: DateTime(2026, 10, 25, 23, 30),
        ),
      ),
    );

    final tile = tester.widget<RoomTimeTile>(find.byType(RoomTimeTile).last);
    expect(tile.time, '11:30 PM');
    expect(tile.day, isNull);
  });

  testWidgets('a start in two days has the date in its pill', (tester) async {
    await tester.pumpWidget(
      cardPage(
        _section(
          start: DateTime(2026, 10, 27, 9),
          end: DateTime(2026, 10, 27, 17),
        ),
      ),
    );

    final tile = tester.widget<RoomTimeTile>(find.byType(RoomTimeTile).first);
    expect(tile.time, '9:00 AM');
    expect(tile.day, 'Oct 27');
  });

  testWidgets('the place card gets its texts and its state', (tester) async {
    await tester.pumpWidget(cardPage(_section()));
    var card = tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard));
    expect(card.title, 'No place yet');
    expect(card.subtitle, 'Add your position.');
    expect(card.hasPlace, isFalse);

    await tester.pumpWidget(cardPage(_section(hasPlace: true)));
    card = tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard));
    expect(card.hasPlace, isTrue);
  });

  testWidgets('a place card is a card with a place unless it is told not to', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        TimeAndPlaceSection(
          start: DateTime(2026, 10, 25, 21),
          end: DateTime(2026, 10, 26, 2),
          now: _now,
          placeTitle: 'Here',
          placeSubtitle: '1, 2',
        ),
      ),
    );

    expect(
      tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard)).hasPlace,
      isTrue,
    );
  });

  group('the buttons and the problems (4.10)', () {
    Widget section({
      VoidCallback? onStartTap,
      VoidCallback? onEndTap,
      String? timeProblem,
      String? placeProblem,
      VoidCallback? onPlaceAction,
      bool busy = false,
    }) {
      return TimeAndPlaceSection(
        start: DateTime(2026, 10, 25, 21),
        end: DateTime(2026, 10, 26, 2),
        now: _now,
        placeTitle: 'No place yet',
        placeSubtitle: 'Add your position.',
        hasPlace: false,
        onStartTap: onStartTap,
        onEndTap: onEndTap,
        timeProblem: timeProblem,
        placeProblem: placeProblem,
        placeActionLabel: onPlaceAction == null ? null : 'Use my position',
        onPlaceAction: onPlaceAction,
        placeIsBusy: busy,
      );
    }

    testWidgets('the place button is not busy unless the page says so', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          TimeAndPlaceSection(
            start: DateTime(2026, 10, 25, 21),
            end: DateTime(2026, 10, 26, 2),
            now: _now,
            placeTitle: 'No place yet',
            placeSubtitle: 'Add your position.',
            hasPlace: false,
            placeActionLabel: 'Use my position',
            onPlaceAction: () {},
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('a tap on Starts and on Closes call their own function', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(
        cardPage(
          section(
            onStartTap: () => taps.add('start'),
            onEndTap: () => taps.add('end'),
          ),
        ),
      );

      await tester.tap(find.text('Starts'));
      await tester.tap(find.text('Closes'));

      expect(taps, ['start', 'end']);
    });

    testWidgets('with no functions the tiles are only texts', (tester) async {
      await tester.pumpWidget(cardPage(section()));

      expect(find.byType(InkWell), findsNothing);
    });

    testWidgets(
      'a time problem: the sentence is 6 under the tiles in the error '
      'color, the tile Closes has the line and Starts does not',
      (tester) async {
        await tester.pumpWidget(
          cardPage(section(timeProblem: 'It must close after it starts.')),
        );

        final sentence = tester.getRect(
          find.text('It must close after it starts.'),
        );
        expect(sentence.top, 40 + 68 + 6);
        expect(sentence.left, 0);
        expect(sentence.height, 18);
        final style = tester
            .widget<Text>(find.text('It must close after it starts.'))
            .style!;
        expect(style.color, AppColors.textError);
        expect(style.fontSize, 12);
        final tiles = find.byType(RoomTimeTile);
        expect(tester.widget<RoomTimeTile>(tiles.first).hasProblem, isFalse);
        expect(tester.widget<RoomTimeTile>(tiles.last).hasProblem, isTrue);
      },
    );

    testWidgets('the place card is 16 under the sentence of the time problem', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(section(timeProblem: 'It must close after it starts.')),
      );

      final sentence = tester.getRect(
        find.text('It must close after it starts.'),
      );
      expect(
        tester.getRect(find.byType(RoomPlaceCard)).top - sentence.bottom,
        16,
      );
    });

    testWidgets('no time problem: the place card is 16 under the tiles, as '
        'before', (tester) async {
      await tester.pumpWidget(cardPage(section()));

      expect(tester.getRect(find.byType(RoomPlaceCard)).top, 40 + 68 + 16);
      expect(find.text('It must close after it starts.'), findsNothing);
    });

    testWidgets(
      'the place problem, the button and the spinner go to the card',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(
          cardPage(
            section(
              placeProblem: 'Add your position to use this rule.',
              onPlaceAction: () => taps++,
              busy: true,
            ),
          ),
        );

        final card = tester.widget<RoomPlaceCard>(find.byType(RoomPlaceCard));
        expect(card.errorText, 'Add your position to use this rule.');
        expect(card.actionLabel, 'Use my position');
        expect(card.isBusy, isTrue);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        await tester.tap(find.text('Use my position'));
        expect(taps, 0);
      },
    );

    testWidgets('a button that is not busy can be tapped', (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(section(onPlaceAction: () => taps++)));

      await tester.tap(find.text('Use my position'));

      expect(taps, 1);
    });
  });
}

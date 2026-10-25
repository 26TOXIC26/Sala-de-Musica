import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/review_window_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card *Broadcast Window* of the review page (mini phase 4.11). The numbers come
// from the Figma frame "Music Room — Create Room Review" (`1:286`), card `1:418`, 350
// wide, 16 around the content and 8 between its blocks.

/// Sunday 25 October 2026, 8:30 PM.
final _now = DateTime(2026, 10, 25, 20, 30);

/// A close on the same day (11:30 PM): the period fits on one line.
final _sameDay = DateTime(2026, 10, 25, 23, 30);

Widget _card({DateTime? start, DateTime? end}) {
  return ReviewWindowCard(
    start: start ?? DateTime(2026, 10, 25, 21),
    end: end ?? DateTime(2026, 10, 26, 2),
    now: _now,
  );
}

Rect _boxAround(WidgetTester tester, Finder of) {
  return tester.getRect(
    find.ancestor(of: of, matching: find.byType(DecoratedBox)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the first line', () {
    testWidgets('the tile is 32 x 32 at (16, 19): the chip color, corners of 8, with '
        'a clock of 15 in cyan', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final icon = iconNamed('schedule_17.svg');
      expectSize(tester, icon, 15, 15);
      final tile = _boxAround(tester, icon);
      // The line is 38 high (the two texts); the tile is in its middle, 3 down.
      expect(tile, const Rect.fromLTWH(16, 19, 32, 32));
      expect(tester.getCenter(icon), tile.center);
      expect(
        iconColor(tester, 'schedule_17.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
      final decoration = decorationAround(tester, icon);
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(8));
    });

    testWidgets(
      'the title is 8 after the tile: Inter SemiBold 14, a line of 20, '
      'tracking 0.14; the line under it is Regular 12 in soft',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final title = tester.getRect(find.text('Broadcast Window'));
        expect(title.left, 16 + 32 + 8);
        expect(title.top, 16);
        expect(title.height, 20);
        final style = styleOf(tester, 'Broadcast Window');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 14);
        expect(style.height, closeTo(20 / 14, 0.001));
        expect(style.letterSpacing, 0.14);
        final line = tester.getRect(find.text('Session duration'));
        expect(line.top, 36);
        expect(line.height, 18);
        expect(styleOf(tester, 'Session duration').color, AppColors.textSoft);
      },
    );

    testWidgets(
      'the length is at the right edge, 16 from it: Inter SemiBold 14, a '
      'line of 16, tracking 0.28',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final rect = tester.getRect(find.text('5 Hours Live'));
        expect(rect.right, 350 - 16);
        expect(rect.height, 16);
        // The row is 38 high: the length is in the middle (11 from the top of the row).
        expect(rect.top, closeTo(16 + 11, 0.5));
        final style = styleOf(tester, '5 Hours Live');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.height, closeTo(16 / 14, 0.001));
        expect(style.letterSpacing, 0.28);
        expect(style.color, AppColors.textPrimary);
      },
    );

    testWidgets('says how long: 1 Hour, 45 Minutes, 5 h 30 m', (tester) async {
      await tester.pumpWidget(
        cardPage(
          _card(
            start: DateTime(2026, 10, 25, 21),
            end: DateTime(2026, 10, 25, 22),
          ),
        ),
      );
      expect(find.text('1 Hour Live'), findsOneWidget);

      await tester.pumpWidget(
        cardPage(
          _card(
            start: DateTime(2026, 10, 25, 21),
            end: DateTime(2026, 10, 25, 21, 45),
          ),
        ),
      );
      expect(find.text('45 Minutes Live'), findsOneWidget);

      await tester.pumpWidget(
        cardPage(
          _card(
            start: DateTime(2026, 10, 25, 21),
            end: DateTime(2026, 10, 26, 2, 30),
          ),
        ),
      );
      expect(find.text('5 h 30 m Live'), findsOneWidget);
    });
  });

  group('the box', () {
    testWidgets(
      'is 8 under the first line (y 62): 318 wide, the chip color, corners '
      'of 8, 8 inside',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(end: _sameDay)));

        final box = _boxAround(tester, find.text('Broadcast Period'));
        expect(box.top, 62);
        expect(box.left, 16);
        expect(box.width, 318);
        // 8 + 16 + 2 + 24 + 8 for a period on one line.
        expect(box.height, 58);
        final decoration = decorationAround(
          tester,
          find.text('Broadcast Period'),
        );
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(8));
      },
    );

    testWidgets(
      'the label is Inter Medium 12 in soft; the period is 2 under it: Plus '
      'Jakarta SemiBold 18, a line of 24, tracking -0.09',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(end: _sameDay)));

        final label = tester.getRect(find.text('Broadcast Period'));
        expect(label.left, 16 + 8);
        expect(label.top, 62 + 8);
        expect(label.height, 16);
        final labelStyle = styleOf(tester, 'Broadcast Period');
        expect(labelStyle.fontWeight, FontWeight.w500);
        expect(labelStyle.color, AppColors.textSoft);
        expect(labelStyle.letterSpacing, 0.24);
        const period = 'Tonight · 9:00 PM — 11:30 PM';
        final rect = tester.getRect(find.text(period));
        expect(rect.top, label.bottom + 2);
        expect(rect.height, 24);
        final style = styleOf(tester, period);
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 18);
        expect(style.height, closeTo(24 / 18, 0.001));
        expect(style.letterSpacing, -0.09);
      },
    );

    testWidgets(
      'the small icon is 17.5 x 12.5 in cyan, 8 from the right of the box',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(end: _sameDay)));

        final icon = iconNamed('nightlife_17.svg');
        expectSize(tester, icon, 17.5, 12.5);
        expect(tester.getRect(icon).right, 350 - 16 - 8);
        expect(
          iconColor(tester, 'nightlife_17.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        final box = _boxAround(tester, find.text('Broadcast Period'));
        expect(tester.getCenter(icon).dy, closeTo(box.center.dy, 0.01));
      },
    );

    testWidgets('the card ends 16 under the box', (tester) async {
      await tester.pumpWidget(cardPage(_card(end: _sameDay)));

      expect(
        tester.getSize(find.byType(ReviewWindowCard)).height,
        16 + 38 + 8 + 58 + 16,
      );
    });

    testWidgets(
      'an overnight period is longer and takes 2 lines: the box and the '
      'card are 24 higher',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final period = tester.getRect(
          find.text('Tonight · 9:00 PM — 2:00 AM +1 Day'),
        );
        expect(period.height, 48);
        final box = _boxAround(tester, find.text('Broadcast Period'));
        expect(box.height, 58 + 24);
        expect(
          tester.getSize(find.byType(ReviewWindowCard)).height,
          16 + 38 + 8 + 82 + 16,
        );
      },
    );
  });

  group('periodText', () {
    test('tonight, the close on the next day: +1 Day', () {
      expect(
        ReviewWindowCard.periodText(
          DateTime(2026, 10, 25, 21),
          DateTime(2026, 10, 26, 2),
          _now,
        ),
        'Tonight · 9:00 PM — 2:00 AM +1 Day',
      );
    });

    test('the close on the same day: no more words', () {
      expect(
        ReviewWindowCard.periodText(
          DateTime(2026, 10, 25, 21),
          DateTime(2026, 10, 25, 23, 30),
          _now,
        ),
        'Tonight · 9:00 PM — 11:30 PM',
      );
    });

    test('tomorrow, a date, and +2 Days', () {
      expect(
        ReviewWindowCard.periodText(
          DateTime(2026, 10, 26, 10),
          DateTime(2026, 10, 26, 12),
          _now,
        ),
        'Tomorrow · 10:00 AM — 12:00 PM',
      );
      expect(
        ReviewWindowCard.periodText(
          DateTime(2026, 10, 30, 20),
          DateTime(2026, 11, 1, 1),
          _now,
        ),
        'Oct 30 · 8:00 PM — 1:00 AM +2 Days',
      );
    });

    test('this morning is Today, not Tonight', () {
      expect(
        ReviewWindowCard.periodText(
          DateTime(2026, 10, 25, 9),
          DateTime(2026, 10, 25, 11),
          _now,
        ),
        'Today · 9:00 AM — 11:00 AM',
      );
    });
  });

  testWidgets(
    'nothing is drawn for the playlist that is recorded in a library',
    (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.textContaining('Crate Library'), findsNothing);
      expect(find.textContaining('archiving'), findsNothing);
    },
  );

  group('more checks from the break run (4.11)', () {
    testWidgets('the card has the shadow of the header of the player', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere(
            (d) => d.color == AppColors.surfaceTextField && d.boxShadow != null,
          );
      expect(decoration.boxShadow, AppShadows.playerHeader);
    });

    testWidgets('the line under the title has a tracking of 0.12', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(styleOf(tester, 'Session duration').letterSpacing, 0.12);
    });

    testWidgets('the length is 8 after the two texts', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final texts = tester.getRect(
        find
            .ancestor(
              of: find.text('Broadcast Window'),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(tester.getRect(find.text('5 Hours Live')).left - texts.right, 8);
    });

    testWidgets('the small icon is 8 after the period', (tester) async {
      await tester.pumpWidget(cardPage(_card(end: _sameDay)));

      final texts = tester.getRect(
        find
            .ancestor(
              of: find.text('Broadcast Period'),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(
        tester.getRect(iconNamed('nightlife_17.svg')).left - texts.right,
        8,
      );
    });
  });
}

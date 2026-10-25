import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/live_room_data.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The queue of the live room (mini phase 4.13). The numbers come from the Figma frame
// `1:1355`: the heading `1:1475` and the rows `1:1483` and `1:1510`, 350 wide.

const _track = LiveRoomTrack(
  title: 'Borderline',
  artist: 'Tame Impala',
  cover: AssetImage('assets/images/room_borderline.jpg'),
  votes: 24,
  isMine: true,
);

Widget _row({
  int rank = 1,
  LiveRoomTrack track = _track,
  VoidCallback? onVote,
}) {
  return LiveRoomTrackRow(rank: rank, track: track, onVote: onVote);
}

Rect _box(WidgetTester tester, Finder of) {
  return tester.getRect(
    find.ancestor(of: of, matching: find.byType(DecoratedBox)).first,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the heading', () {
    testWidgets('is 350 x 30', (tester) async {
      await tester.pumpWidget(cardPage(const LiveRoomQueueHeading()));

      expect(
        tester.getRect(find.byType(LiveRoomQueueHeading)),
        const Rect.fromLTWH(0, 0, 350, 30),
      );
    });

    testWidgets(
      'Up Next is Plus Jakarta SemiBold 22, a line of 30, tracking -0.22',
      (tester) async {
        await tester.pumpWidget(cardPage(const LiveRoomQueueHeading()));

        final rect = tester.getRect(find.text('Up Next'));
        expect(rect.left, 0);
        expect(rect.height, 30);
        final style = styleOf(tester, 'Up Next');
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 22);
        expect(style.height, closeTo(30 / 22, 0.001));
        expect(style.letterSpacing, -0.22);
      },
    );

    testWidgets(
      'the chip is 8 after it, 20 high: the card color, 8 and 2 inside',
      (tester) async {
        await tester.pumpWidget(cardPage(const LiveRoomQueueHeading()));

        final title = tester.getRect(find.text('Up Next'));
        final chip = _box(tester, find.text('Democratic Queue'));
        expect(chip.left, title.right + 8);
        expect(chip.height, 20);
        expect(chip.top, 5);
        final words = tester.getRect(find.text('Democratic Queue'));
        expect(words.left - chip.left, 8);
        expect(chip.right - words.right, 8);
        final decoration = decorationAround(
          tester,
          find.text('Democratic Queue'),
        );
        expect(decoration.color, AppColors.surfaceCard);
        expect(decoration.borderRadius, BorderRadius.circular(999));
        final style = styleOf(tester, 'Democratic Queue');
        expect(style.fontWeight, FontWeight.w400);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'Top voted plays next is at the right edge: Inter Regular 12, a line '
      'of 18, tracking 0.12, soft',
      (tester) async {
        await tester.pumpWidget(cardPage(const LiveRoomQueueHeading()));

        final rect = tester.getRect(find.text('Top voted plays next'));
        expect(rect.right, 350);
        // The whole sentence shows (Figma: 121 wide), not cut with three dots.
        expect(rect.width, closeTo(121, 2));
        expect(rect.height, 18);
        expect(rect.top, 6);
        final style = styleOf(tester, 'Top voted plays next');
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
      },
    );
  });

  group('a row', () {
    testWidgets('is 350 x 64: the chip color, corners of 12, 8 inside', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row()));

      expect(
        tester.getRect(find.byType(LiveRoomTrackRow)),
        const Rect.fromLTWH(0, 0, 350, 64),
      );
      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.color == AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('only the first row has the light shadow', (tester) async {
      BoxDecoration rowDecoration() {
        return tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .map((box) => box.decoration)
            .whereType<BoxDecoration>()
            .firstWhere((d) => d.color == AppColors.surfaceChip);
      }

      await tester.pumpWidget(cardPage(_row()));
      expect(rowDecoration().boxShadow, AppShadows.subtle);

      await tester.pumpWidget(cardPage(_row(rank: 2)));
      expect(rowDecoration().boxShadow, isNull);
    });

    testWidgets(
      'the cover is 48 x 48 at x 40 with corners of 8; the first has the '
      'cyan tint on it, the others none',
      (tester) async {
        await tester.pumpWidget(cardPage(_row()));

        final cover = tester.getRect(find.byType(Image));
        expect(cover, const Rect.fromLTWH(40, 8, 48, 48));
        final clip = tester.widget<ClipRRect>(
          find
              .ancestor(
                of: find.byType(Image),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(clip.borderRadius, BorderRadius.circular(8));
        final tint = find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox && widget.color == AppColors.surfaceTealTint,
        );
        expect(tint, findsOneWidget);
        expect(tester.getRect(tint), cover);

        await tester.pumpWidget(cardPage(_row(rank: 2)));
        expect(tint, findsNothing);
      },
    );

    testWidgets('a song with no cover shows the music note', (tester) async {
      await tester.pumpWidget(
        cardPage(
          _row(
            track: const LiveRoomTrack(title: 'x', artist: 'y', votes: 1),
          ),
        ),
      );

      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
    });
  });

  group('the rank', () {
    testWidgets(
      'the first is a Bold cyan 1 with a small cyan triangle under it',
      (tester) async {
        await tester.pumpWidget(cardPage(_row()));

        final rect = tester.getRect(find.text('1'));
        expect(rect.height, 24);
        expect(rect.center.dx, 8 + 12);
        final style = styleOf(tester, '1');
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w700);
        expect(style.fontSize, 18);
        expect(style.height, closeTo(24 / 18, 0.001));
        expect(style.letterSpacing, -0.09);
        expect(style.color, AppColors.actionPrimary);
        final caret = tester.getRect(iconNamed('caret_up_5.svg'));
        expect(caret.size, const Size(5, 2.5));
        expect(caret.top, rect.bottom);
        expect(caret.center.dx, rect.center.dx);
        expect(
          iconColor(tester, 'caret_up_5.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('the others are a SemiBold soft number with no triangle', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row(rank: 3)));

      final style = styleOf(tester, '3');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.textSoft);
      expect(iconNamed('caret_up_5.svg'), findsNothing);
    });

    testWidgets('the rank column is 24 wide: the cover starts 8 after it', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row(rank: 2)));

      expect(tester.getRect(find.byType(Image)).left, 8 + 24 + 8);
    });
  });

  group('the name and the artist', () {
    testWidgets(
      'start 8 after the cover (x 96): the name is Inter SemiBold 14, a line '
      'of 20, tracking 0.14; the artist is Regular 12, a line of 18, soft',
      (tester) async {
        await tester.pumpWidget(cardPage(_row(rank: 2)));

        final name = tester.getRect(find.text('Borderline'));
        final artist = tester.getRect(find.text('Tame Impala'));
        expect(name.left, 96);
        expect(name.height, 20);
        expect(artist.left, 96);
        expect(artist.top, name.bottom);
        expect(artist.height, 18);
        final nameStyle = styleOf(tester, 'Borderline');
        expect(nameStyle.fontWeight, FontWeight.w600);
        expect(nameStyle.height, closeTo(20 / 14, 0.001));
        expect(nameStyle.letterSpacing, 0.14);
        final artistStyle = styleOf(tester, 'Tame Impala');
        expect(artistStyle.fontWeight, FontWeight.w400);
        expect(artistStyle.letterSpacing, 0.12);
        expect(artistStyle.color, AppColors.textSoft);
      },
    );

    testWidgets('the two texts are in the middle of the row (64 high)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row(rank: 2)));

      final name = tester.getRect(find.text('Borderline'));
      final artist = tester.getRect(find.text('Tame Impala'));
      expect((name.top + artist.bottom) / 2, 32);
    });

    testWidgets(
      'the first row has the tag NEXT, 6 after the name: cyan words on a '
      'tint of cyan, corners of 4',
      (tester) async {
        await tester.pumpWidget(cardPage(_row()));

        final name = tester.getRect(find.text('Borderline'));
        final tag = _box(tester, find.text('NEXT'));
        expect(tag.left, name.right + 6);
        expect(tag.height, 15);
        final words = tester.getRect(find.text('NEXT'));
        expect(words.left - tag.left, 6);
        expect(tag.right - words.right, 6);
        final decoration = decorationAround(tester, find.text('NEXT'));
        expect(decoration.color, AppColors.effectTealGlow);
        expect(decoration.borderRadius, BorderRadius.circular(4));
        final style = styleOf(tester, 'NEXT');
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 10);
        expect(style.height, closeTo(15 / 10, 0.001));
        expect(style.letterSpacing, 0.5);
        expect(style.color, AppColors.actionPrimary);
      },
    );

    testWidgets('the other rows have no tag', (tester) async {
      await tester.pumpWidget(cardPage(_row(rank: 2)));

      expect(find.text('NEXT'), findsNothing);
    });

    testWidgets('a long name and a long artist stay on one line', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          _row(
            track: LiveRoomTrack(
              title: 'A very long name of a song ' * 5,
              artist: 'An artist with a very long name ' * 5,
              votes: 3,
            ),
          ),
        ),
      );

      for (final start in ['A very long name', 'An artist with']) {
        final text = tester.widget<Text>(find.textContaining(start));
        expect(text.maxLines, 1, reason: start);
        expect(text.overflow, TextOverflow.ellipsis, reason: start);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('nothing is drawn for the votes of the last minutes or for who '
        'queued the song', (tester) async {
      await tester.pumpWidget(cardPage(_row()));

      expect(find.textContaining('votes in last'), findsNothing);
      expect(find.textContaining('Queued by'), findsNothing);
      expect(find.textContaining('Suggested by'), findsNothing);
    });
  });

  group('the vote button', () {
    testWidgets(
      'is 40 high at the right: 8 from the edge, 12 inside, a thumb of 14 '
      'x 13.3, 6, the score',
      (tester) async {
        await tester.pumpWidget(cardPage(_row()));

        final button = tester.getRect(
          find
              .ancestor(of: find.text('24'), matching: find.byType(InkWell))
              .first,
        );
        expect(button.right, 350 - 8);
        expect(button.height, 40);
        expect(button.center.dy, 32);
        final thumb = tester.getRect(iconNamed('thumb_up_12.svg'));
        expect(thumb.left - button.left, 12);
        expect(thumb.width, closeTo(14, 0.001));
        expect(thumb.height, closeTo(13.3333, 0.001));
        final score = tester.getRect(find.text('24'));
        expect(score.left - thumb.right, 6);
        expect(button.right - score.right, 12);
        // Figma: 63 wide for 24.
        expect(button.width, closeTo(63, 1));
      },
    );

    testWidgets('the score is Inter SemiBold 14, a line of 16, tracking 0.28', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row()));

      final style = styleOf(tester, '24');
      expect(style.fontWeight, FontWeight.w600);
      expect(style.fontSize, 14);
      expect(style.height, closeTo(16 / 14, 0.001));
      expect(style.letterSpacing, 0.28);
    });

    testWidgets(
      'the song that I voted for: a cyan button with the thumb and the '
      'score in the page color, and the light shadow',
      (tester) async {
        await tester.pumpWidget(cardPage(_row()));

        final material = tester.widget<Material>(
          find
              .ancestor(of: find.text('24'), matching: find.byType(Material))
              .first,
        );
        expect(material.color, AppColors.actionPrimary);
        expect(material.borderRadius, BorderRadius.circular(12));
        expect(styleOf(tester, '24').color, AppColors.textOnPrimary);
        expect(
          iconColor(tester, 'thumb_up_12.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        expect(
          decorationAround(tester, find.byType(InkWell).last).boxShadow,
          AppShadows.subtle,
        );
      },
    );

    testWidgets(
      'a song that I did not vote for: the card color, and the thumb and '
      'the score in the soft color',
      (tester) async {
        await tester.pumpWidget(
          cardPage(
            _row(
              rank: 2,
              track: const LiveRoomTrack(
                title: 'Telepatía',
                artist: 'Kali Uchis',
                votes: 19,
              ),
            ),
          ),
        );

        final material = tester.widget<Material>(
          find
              .ancestor(of: find.text('19'), matching: find.byType(Material))
              .first,
        );
        expect(material.color, AppColors.surfaceCard);
        expect(styleOf(tester, '19').color, AppColors.textSoft);
        expect(
          iconColor(tester, 'thumb_up_12.svg'),
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
        expect(
          decorationAround(tester, find.byType(InkWell).last).boxShadow,
          isNull,
        );
      },
    );

    testWidgets('a tap calls onVote; with none a tap does nothing', (
      tester,
    ) async {
      var votes = 0;
      await tester.pumpWidget(cardPage(_row(onVote: () => votes++)));
      await tester.tap(find.text('24'));
      expect(votes, 1);

      await tester.pumpWidget(cardPage(_row()));
      await tester.tap(find.text('24'));
      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'a screen reader hears: Vote for the song, currently N votes, and if '
      'it is mine',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(cardPage(_row()));

        final node = tester.getSemantics(
          find.bySemanticsLabel('Vote for Borderline, currently 24 votes'),
        );
        expect(node.flagsCollection.isButton, isTrue);
        expect(node.flagsCollection.isSelected.toBoolOrNull(), isTrue);
        expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);

        await tester.pumpWidget(
          cardPage(
            _row(
              track: const LiveRoomTrack(title: 'x', artist: 'y', votes: 1),
            ),
          ),
        );
        final other = tester.getSemantics(
          find.bySemanticsLabel('Vote for x, currently 1 votes'),
        );
        expect(other.flagsCollection.isSelected.toBoolOrNull(), isFalse);
        handle.dispose();
      },
    );
  });

  group('more checks from the break run (4.13)', () {
    testWidgets('the texts stop 8 before the vote button', (tester) async {
      await tester.pumpWidget(cardPage(_row(rank: 2)));

      final texts = tester.getRect(
        find
            .ancestor(
              of: find.text('Borderline'),
              matching: find.byType(Column),
            )
            .first,
      );
      final button = tester.getRect(
        find
            .ancestor(of: find.text('24'), matching: find.byType(InkWell))
            .first,
      );
      expect(button.left - texts.right, 8);
    });

    testWidgets('a song with no cover has a music note of 18 high', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          _row(
            track: const LiveRoomTrack(title: 'x', artist: 'y', votes: 1),
          ),
        ),
      );

      expectSize(tester, iconNamed('music_note_13.svg'), 12, 18);
    });

    testWidgets('the cover fills its square (cut at the sides, not squeezed)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_row()));

      expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.cover);
    });
  });
}

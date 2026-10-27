import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// One song of the editor (mini phase 5.8): Figma `1:89` (a song added a short while ago,
// 350 x 74) and `1:110` (a song with a plain line, 72 high without the notes). 8 inside and
// 8 between the parts: the handle (32 x 48), the cover (48), the words, the three dots (40).

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _row({
  String title = 'Nightcall',
  String artist = 'Kavinsky',
  String length = '4:18',
  String? added = 'Added by Sara 2m ago',
  bool recent = true,
  ImageProvider? cover,
  VoidCallback? onMore,
  bool showMore = true,
  int? dragIndex,
  bool showGrip = true,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: EditorTrackRow(
        title: title,
        artist: artist,
        lengthText: length,
        addedText: added,
        isRecent: recent,
        cover: cover ?? _pixel,
        onMore: onMore,
        showMore: showMore,
        dragIndex: dragIndex,
        showGrip: showGrip,
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the size', () {
    testWidgets('a song added a short while ago is 350 x 74', (tester) async {
      await tester.pumpWidget(_row());

      expect(
        tester.getRect(find.byType(EditorTrackRow)),
        const Rect.fromLTWH(0, 0, 350, 74),
      );
    });

    testWidgets(
      'a song with a plain line is 72 high (no dot, no 2 above the line)',
      (tester) async {
        await tester.pumpWidget(_row(added: 'Added by Devon', recent: false));

        expect(tester.getSize(find.byType(EditorTrackRow)).height, 72);
      },
    );

    testWidgets(
      'a song with no line is as high as its handle and its cover plus the '
      'padding: 64',
      (tester) async {
        await tester.pumpWidget(_row(added: null));

        expect(tester.getSize(find.byType(EditorTrackRow)).height, 64);
      },
    );

    testWidgets('has the card color, corners of 12 and a very light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      final decoration = decorationAround(tester, find.text('Nightcall'));
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.subtle);
    });
  });

  group('the parts', () {
    testWidgets(
      'the handle: a grip of 8.3 x 13.3 in the middle of a box of 32 x 48 '
      'at (8, 13)',
      (tester) async {
        await tester.pumpWidget(_row());

        final grip = tester.getRect(iconNamed('grip_13.svg'));
        expectSize(tester, iconNamed('grip_13.svg'), 8.33333, 13.3333);
        expect(grip.center.dx, closeTo(8 + 16, 0.01));
        expect(grip.center.dy, closeTo(13 + 24, 0.01));
        expect(
          iconColor(tester, 'grip_13.svg'),
          const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
        );
      },
    );

    testWidgets('the cover: 48 x 48 at (48, 13), corners of 8', (tester) async {
      await tester.pumpWidget(_row());

      expect(
        tester.getRect(find.byType(Image)),
        const Rect.fromLTWH(48, 13, 48, 48),
      );
      expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.cover);
      final clip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(EditorTrackRow),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(clip.borderRadius, BorderRadius.circular(8));
    });

    testWidgets('no cover: the music note of 18', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorTrackRow(title: 'T', artist: 'A', lengthText: '1:00'),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      expectSize(tester, iconNamed('music_note_13.svg'), 12, 18);
    });

    testWidgets('the title: at (104, 8), 20 high; Inter Semi Bold 14', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      final title = tester.getRect(find.text('Nightcall'));
      expect(title.topLeft, const Offset(104, 8));
      expect(title.height, 20);
      final style = styleOf(tester, 'Nightcall');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.textPrimary);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
    });

    testWidgets(
      'the length: a box of 18 high, 4 after the title, with 6 at the '
      'sides, the page color, corners of 4',
      (tester) async {
        await tester.pumpWidget(_row());

        final title = tester.getRect(find.text('Nightcall'));
        final box = find.ancestor(
          of: find.text('4:18'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.backgroundPage,
          ),
        );
        final rect = tester.getRect(box);
        expect(rect.left - title.right, 4);
        expect(rect.height, 18);
        expect(rect.top, 9);
        expect(tester.getRect(find.text('4:18')).left - rect.left, 6);
        expect(
          (tester.widget<DecoratedBox>(box).decoration as BoxDecoration)
              .borderRadius,
          BorderRadius.circular(4),
        );
        final style = styleOf(tester, '4:18');
        expect(style.color, AppColors.textSoft);
        expect(style.fontSize, 12);
        expect(style.letterSpacing, 0.12);
      },
    );

    testWidgets('a song with no length has no box for it', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorTrackRow(title: 'Nightcall', artist: 'Kavinsky'),
          ),
        ),
      );

      expect(find.text('Nightcall'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.backgroundPage,
        ),
        findsNothing,
      );
      expect(tester.getSize(find.byType(EditorTrackRow)).height, 64);
    });

    testWidgets('the artist: right under the title, 18 high, soft', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      final artist = tester.getRect(find.text('Kavinsky'));
      expect(artist.topLeft, const Offset(104, 28));
      expect(artist.height, 18);
      expect(styleOf(tester, 'Kavinsky').color, AppColors.textSoft);
      expect(styleOf(tester, 'Kavinsky').letterSpacing, 0.12);
    });

    testWidgets(
      'a song added a short while ago: a green dot of 6, 4 before the '
      'line, and the line is green; 2 under the artist',
      (tester) async {
        await tester.pumpWidget(_row());

        final line = tester.getRect(find.text('Added by Sara 2m ago'));
        expect(line.top, 48);
        expect(line.height, 18);
        expect(
          styleOf(tester, 'Added by Sara 2m ago').color,
          AppColors.statusSuccess,
        );
        final dot = tester.getRect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.statusSuccess,
          ),
        );
        expect(dot, const Rect.fromLTWH(104, 54, 6, 6));
        expect(line.left - dot.right, 4);
      },
    );

    testWidgets('an older song: the line is soft, with no dot, right under the '
        'artist', (tester) async {
      await tester.pumpWidget(_row(added: 'Added by Devon', recent: false));

      final line = tester.getRect(find.text('Added by Devon'));
      expect(line.topLeft, const Offset(104, 46));
      expect(styleOf(tester, 'Added by Devon').color, AppColors.textSoft);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.statusSuccess,
        ),
        findsNothing,
      );
    });

    testWidgets('the three dots: a round button of 40 at the right, 8 from the '
        'edge', (tester) async {
      await tester.pumpWidget(_row());

      final icon = tester.getRect(iconNamed('more_vertical_13.svg'));
      expectSize(tester, iconNamed('more_vertical_13.svg'), 3.33333, 13.3333);
      expect(icon.center.dx, closeTo(302 + 20, 0.01));
      expect(icon.center.dy, closeTo(17 + 20, 0.01));
      expect(
        iconColor(tester, 'more_vertical_13.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });
  });

  group('long words', () {
    testWidgets(
      'are cut with … on one line each, and the three dots stay put',
      (tester) async {
        await tester.pumpWidget(
          _row(
            title: 'Title ' * 30,
            artist: 'Artist ' * 30,
            added: 'Added by ${'Name ' * 30}',
          ),
        );

        expect(tester.takeException(), isNull);
        for (final text in [
          'Title ' * 30,
          'Artist ' * 30,
          'Added by ${'Name ' * 30}',
        ]) {
          expect(
            tester.widget<Text>(find.text(text)).overflow,
            TextOverflow.ellipsis,
          );
          expect(tester.getSize(find.text(text)).height, lessThanOrEqualTo(20));
        }
        expect(tester.getSize(find.byType(EditorTrackRow)).height, 74);
        expect(
          tester.getRect(iconNamed('more_vertical_13.svg')).center.dx,
          closeTo(322, 0.01),
        );
        // The length keeps its place after the title.
        expect(tester.getRect(find.text('4:18')).right, lessThan(302));
        // The words end 8 before the three dots (they start at x 302).
        expect(tester.getRect(find.text('Artist ' * 30)).right, 294);
      },
    );
  });

  group('the taps and the screen reader', () {
    testWidgets('a song made with no isRecent is not recent: no dot', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorTrackRow(
              title: 'T',
              artist: 'A',
              lengthText: '1:00',
              addedText: 'Added by Sara',
            ),
          ),
        ),
      );

      expect(styleOf(tester, 'Added by Sara').color, AppColors.textSoft);
      expect(tester.getSize(find.byType(EditorTrackRow)).height, 72);
    });

    testWidgets('the dot of a recent song is round', (tester) async {
      await tester.pumpWidget(_row());

      final dot = tester.widget<DecoratedBox>(
        find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.statusSuccess,
        ),
      );
      expect((dot.decoration as BoxDecoration).shape, BoxShape.circle);
    });

    testWidgets('the cover has the raised color under the picture', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      final colors = tester
          .widgetList<ColoredBox>(
            find.descendant(
              of: find.byType(EditorTrackRow),
              matching: find.byType(ColoredBox),
            ),
          )
          .map((box) => box.color);
      expect(colors, contains(AppColors.surfaceRaised));
    });

    testWidgets('the button of the three dots is 40 x 40', (tester) async {
      await tester.pumpWidget(_row(onMore: () {}));

      final button = find.ancestor(
        of: iconNamed('more_vertical_13.svg'),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(button), const Size(40, 40));
      expect(tester.getTopLeft(button), const Offset(302, 17));
    });

    testWidgets('with showMore off the three dots are not drawn, and the words '
        'keep their room', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_row(onMore: () {}));
      expect(find.bySemanticsLabel('More options for Nightcall'), findsOne);
      final withDots = tester.getRect(find.text('Nightcall'));
      final withDotsRow = tester.getRect(find.byType(EditorTrackRow));

      await tester.pumpWidget(_row(showMore: false));

      expect(iconNamed('more_vertical_13.svg'), findsNothing);
      expect(find.bySemanticsLabel('More options for Nightcall'), findsNothing);
      expect(tester.getRect(find.text('Nightcall')), withDots);
      expect(tester.getRect(find.byType(EditorTrackRow)), withDotsRow);
      handle.dispose();
    });

    testWidgets('a row made with no options has the three dots', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorTrackRow(title: 'Nightcall', artist: 'Kavinsky'),
          ),
        ),
      );

      expect(iconNamed('more_vertical_13.svg'), findsOneWidget);
    });

    testWidgets('without the three dots a long title has the same room as with '
        'them (their 40 stay empty)', (tester) async {
      final long = List.filled(20, 'Endless').join(' ');
      await tester.pumpWidget(_row(title: long, onMore: () {}));
      final withDots = tester.getSize(find.text(long)).width;

      await tester.pumpWidget(_row(title: long, showMore: false));

      expect(tester.getSize(find.text(long)).width, withDots);
    });

    testWidgets('the handle is only a picture when the row has no dragIndex', (
      tester,
    ) async {
      await tester.pumpWidget(_row());

      expect(find.byType(ReorderableDragStartListener), findsNothing);
      expect(iconNamed('grip_13.svg'), findsOneWidget);
    });

    testWidgets('with a dragIndex the handle starts the drag of that row, and '
        'the cursor is a hand that grabs', (tester) async {
      await tester.pumpWidget(_row(dragIndex: 3));

      final listener = tester.widget<ReorderableDragStartListener>(
        find.byType(ReorderableDragStartListener),
      );
      expect(listener.index, 3);
      // The listener is around the box of the handle: 32 x 48, at the left.
      expect(
        tester.getRect(find.byType(ReorderableDragStartListener)),
        const Rect.fromLTWH(8, 13, 32, 48),
      );
      final cursor = tester
          .widgetList<MouseRegion>(
            find.descendant(
              of: find.byType(EditorTrackRow),
              matching: find.byType(MouseRegion),
            ),
          )
          .where((region) => region.cursor == SystemMouseCursors.grab);
      expect(cursor, hasLength(1));
    });

    testWidgets('only the handle starts a drag: the rest of the row does not', (
      tester,
    ) async {
      await tester.pumpWidget(_row(dragIndex: 0));

      expect(find.byType(ReorderableDragStartListener), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Nightcall'),
          matching: find.byType(ReorderableDragStartListener),
        ),
        findsNothing,
      );
    });

    testWidgets('with showGrip off there is no handle, and the cover starts 8 '
        'from the edge', (tester) async {
      await tester.pumpWidget(_row(showGrip: false, dragIndex: 0));

      expect(iconNamed('grip_13.svg'), findsNothing);
      expect(find.byType(ReorderableDragStartListener), findsNothing);
      final cover = tester.getRect(
        find.descendant(
          of: find.byType(EditorTrackRow),
          matching: find.byType(Image),
        ),
      );
      expect(cover.left, 8);
    });

    testWidgets('with the handle the cover starts 48 from the edge (8, the '
        'handle of 32, and 8)', (tester) async {
      await tester.pumpWidget(_row());

      final cover = tester.getRect(
        find.descendant(
          of: find.byType(EditorTrackRow),
          matching: find.byType(Image),
        ),
      );
      expect(cover.left, 48);
    });

    testWidgets('a row made with no options has the handle', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: EditorTrackRow(title: 'Nightcall', artist: 'Kavinsky'),
          ),
        ),
      );

      expect(iconNamed('grip_13.svg'), findsOneWidget);
    });

    testWidgets('the three dots call onMore; with none a tap does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_row(onMore: () => taps++));
      await tester.tap(iconNamed('more_vertical_13.svg'));
      expect(taps, 1);

      await tester.pumpWidget(_row());
      await tester.tap(iconNamed('more_vertical_13.svg'));
      await tester.tap(find.text('Nightcall'));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(taps, 1);
    });

    testWidgets(
      'a screen reader hears the three dots as a button that names the '
      'song',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(_row(onMore: () {}));

        expect(
          tester.getSemantics(
            find.bySemanticsLabel('More options for Nightcall'),
          ),
          isSemantics(
            label: 'More options for Nightcall',
            isButton: true,
            hasTapAction: true,
            hasEnabledState: true,
            isEnabled: true,
          ),
        );
        handle.dispose();
      },
    );

    testWidgets('the grip is not read: it does nothing yet', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_row());

      expect(find.bySemanticsLabel(RegExp('rag|eorder|rip')), findsNothing);
      handle.dispose();
    });
  });
}

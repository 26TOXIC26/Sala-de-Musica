import 'dart:ui';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/live_badge.dart';

// The big card of the live room (mini phase 4.13). The numbers come from the Figma frame
// `1:1355`, card `1:1398`: 350 wide, 16 inside, 16 between the blocks.

const _cover = AssetImage('assets/images/event_cover_live.jpg');

Widget _card({
  String title = 'Daylight',
  String artist = 'Harry Styles',
  ImageProvider? cover = _cover,
  double progress = 0.48,
  VoidCallback? onHeart,
  VoidCallback? onPlay,
  bool isPlaying = false,
  bool isPreparing = false,
}) {
  return LiveRoomNowCard(
    title: title,
    artist: artist,
    cover: cover,
    progress: progress,
    isPlaying: isPlaying,
    isPreparing: isPreparing,
    onHeart: onHeart,
    onPlay: onPlay,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 wide, the chip color, corners of 12, the shadow of a '
        'floating card', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(tester.getSize(find.byType(LiveRoomNowCard)).width, 350);
      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.color == AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });

    testWidgets(
      'is 406 high with an artist of one line (16, 192, 16, 50, 16, 32, '
      '16, 52, 16)',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        expect(tester.getSize(find.byType(LiveRoomNowCard)).height, 406);
      },
    );

    testWidgets('an artist of two lines makes it 22 higher: 428, like Figma', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_card(artist: 'Harry Styles (BADBADNOTGOOD Rework) ' * 2)),
      );

      expect(tester.getSize(find.byType(LiveRoomNowCard)).height, 428);
    });

    testWidgets('cuts what goes outside at its round corners', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final clip = tester.widget<ClipRRect>(
        find
            .ancestor(
              of: find.byType(ImageFiltered).first,
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(clip.borderRadius, BorderRadius.circular(12));
    });

    testWidgets(
      'has two soft glows of 176: cyan at the top right, light blue at '
      'the bottom left, blurred',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final glows = find.byType(ImageFiltered);
        expect(glows, findsNWidgets(2));
        final first = tester.getRect(glows.at(0));
        final second = tester.getRect(glows.at(1));
        // Cyan: 64 outside of the top and of the right side (350 wide).
        expect(first, const Rect.fromLTWH(350 + 64 - 176, -64, 176, 176));
        // Light blue: 64 outside of the left side and of the bottom (406 high).
        expect(second, const Rect.fromLTWH(-64, 406 + 64 - 176, 176, 176));
        final colors = [
          for (final index in [0, 1])
            (tester
                        .widget<DecoratedBox>(
                          find.descendant(
                            of: glows.at(index),
                            matching: find.byType(DecoratedBox),
                          ),
                        )
                        .decoration
                    as BoxDecoration)
                .color,
        ];
        expect(colors[0], AppColors.surfaceTealTint);
        expect(colors[1], AppColors.textWarning.withValues(alpha: 0.10));
        final filter = tester.widget<ImageFiltered>(glows.first).imageFilter;
        expect(filter, ImageFilter.blur(sigmaX: 16, sigmaY: 16));
      },
    );
  });

  group('the cover and the disc', () {
    testWidgets(
      'the cover is 176 x 176 in the middle (16 + 71 from the left, 16 + 8 '
      'from the top)',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final cover = tester.getRect(find.byType(Image).first);
        expect(cover, const Rect.fromLTWH(87, 24, 176, 176));
      },
    );

    testWidgets('the cover has corners of 8, the card color behind it and a '
        'big soft shadow', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final decoration = decorationAround(tester, find.byType(Image).first);
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      expect(decoration.boxShadow, AppShadows.liveCover);
      final clip = tester.widget<ClipRRect>(
        find
            .ancestor(
              of: find.byType(Image).first,
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(clip.borderRadius, BorderRadius.circular(8));
    });

    testWidgets('a song with no cover shows the music note', (tester) async {
      await tester.pumpWidget(cardPage(_card(cover: null)));

      expect(find.byType(EventCoverPlaceholder), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets(
      'the disc is 176 wide and comes out of the cover on the right: its '
      'middle is 112 right of the left side of the cover',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final discs = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.backgroundPage,
        );
        // The biggest circle in the page color is the disc.
        final outer = tester.getRect(discs.first);
        expect(outer.size, const Size(176, 176));
        expect(outer.center.dx, closeTo(87 + 112, 0.01));
        expect(outer.center.dy, closeTo(24 + 88, 0.01));
      },
    );

    testWidgets(
      'the disc has four rings: 144 in the card color, 96 in the page '
      'color, 48 in cyan, and a hole of 12',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        Rect ring(Color color, double size) {
          final finder = find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
                (widget.decoration as BoxDecoration).color == color,
          );
          return tester.getRect(
            finder
                .evaluate()
                .map((e) => find.byElementPredicate((x) => x == e))
                .firstWhere((f) => tester.getSize(f).width == size),
          );
        }

        final c = Offset(87 + 112, 24 + 88);
        expect(ring(AppColors.surfaceCard, 144).center.dx, closeTo(c.dx, 0.01));
        expect(
          ring(AppColors.backgroundPage, 96).center.dx,
          closeTo(c.dx, 0.01),
        );
        expect(
          ring(AppColors.actionPrimary, 48).center.dx,
          closeTo(c.dx, 0.01),
        );
        expect(
          ring(AppColors.backgroundPage, 12).center.dy,
          closeTo(c.dy, 0.01),
        );
      },
    );

    testWidgets('nothing is drawn for ON AIR', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.text('ON AIR'), findsNothing);
    });
  });

  group('the title and the artist', () {
    testWidgets(
      'the title is under the stack: Plus Jakarta SemiBold 18, a line of '
      '24, tracking -0.09',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final rect = tester.getRect(find.text('Daylight'));
        expect(rect.left, 16);
        expect(rect.top, 16 + 192 + 16 + 4);
        expect(rect.height, 24);
        final style = styleOf(tester, 'Daylight');
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 18);
        expect(style.height, closeTo(24 / 18, 0.001));
        expect(style.letterSpacing, -0.09);
      },
    );

    testWidgets(
      'the artist is Inter Regular 14, a line of 22, soft, and takes two '
      'lines at most',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final rect = tester.getRect(find.text('Harry Styles'));
        expect(rect.top, 16 + 192 + 16 + 4 + 24);
        expect(rect.height, 22);
        final text = tester.widget<Text>(find.text('Harry Styles'));
        expect(text.maxLines, 2);
        expect(text.overflow, TextOverflow.ellipsis);
        expect(text.style!.fontSize, 14);
        expect(text.style!.color, AppColors.textSoft);
      },
    );

    testWidgets('a long title stays on one line', (tester) async {
      await tester.pumpWidget(cardPage(_card(title: 'A very long title ' * 8)));

      final text = tester.widget<Text>(
        find.textContaining('A very long title'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
    });
  });

  group('the progress line', () {
    testWidgets(
      'is 8 high and 318 wide, 16 under the artist, in the raised color',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final track = tester.getRect(
          find
              .byWidgetPredicate(
                (widget) =>
                    widget is DecoratedBox &&
                    widget.decoration is BoxDecoration &&
                    (widget.decoration as BoxDecoration).color ==
                        AppColors.surfaceRaised,
              )
              .first,
        );
        expect(track, const Rect.fromLTWH(16, 290, 318, 8));
      },
    );

    testWidgets(
      'the cyan part is the part that was played: 48 percent of 318',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final fill = find
            .byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).color ==
                      AppColors.actionPrimary &&
                  (widget.decoration as BoxDecoration).borderRadius ==
                      BorderRadius.circular(999),
            )
            .first;
        expect(tester.getSize(fill).width, closeTo(318 * 0.48, 0.01));
      },
    );

    testWidgets(
      'at the start the cyan part is empty, and a number out of 0 to 1 '
      'is cut',
      (tester) async {
        Finder fill() => find
            .byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).color ==
                      AppColors.actionPrimary &&
                  (widget.decoration as BoxDecoration).borderRadius ==
                      BorderRadius.circular(999),
            )
            .first;
        await tester.pumpWidget(cardPage(_card(progress: 0)));
        expect(tester.getSize(fill()).width, 0);

        await tester.pumpWidget(cardPage(_card(progress: 3)));
        expect(tester.getSize(fill()).width, 318);

        await tester.pumpWidget(cardPage(_card(progress: -1)));
        expect(tester.getSize(fill()).width, 0);
      },
    );

    testWidgets(
      'the times are 6 under the line: Inter Regular 12, a line of 18, '
      'soft, the first on the left and the second on the right',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final first = tester.getRect(find.text('0:00'));
        final second = tester.getRect(find.text('0:30'));
        expect(first.left, 16);
        expect(first.top, 290 + 8 + 6);
        expect(first.height, 18);
        expect(second.right, 334);
        expect(second.top, first.top);
        final style = styleOf(tester, '0:00');
        expect(style.fontWeight, FontWeight.w400);
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets('nothing is drawn for LIVE SYNC or the skip button', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(find.text('LIVE SYNC'), findsNothing);
      expect(find.textContaining('Skip'), findsNothing);
      expect(find.text('2/5'), findsNothing);
    });
  });

  group('the buttons', () {
    testWidgets(
      'the play button is 48 round, cyan, at the right edge (16 inside), '
      '4 under the line of the times; a play of 14 in the page color',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final play = tester.getRect(
          find
              .ancestor(
                of: iconNamed('play_14.svg'),
                matching: find.byType(InkWell),
              )
              .first,
        );
        expect(play, const Rect.fromLTWH(286, 342, 48, 48));
        expect(
          iconColor(tester, 'play_14.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        expectSize(tester, iconNamed('play_14.svg'), 14, 14);
      },
    );

    testWidgets(
      'the heart is 44 round, the card color, 8 before the play button, '
      'with a cyan heart of 16.7 x 15.3',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final heart = tester.getRect(
          find
              .ancestor(
                of: iconNamed('heart_17.svg'),
                matching: find.byType(InkWell),
              )
              .first,
        );
        expect(heart, const Rect.fromLTWH(234, 344, 44, 44));
        expectSize(tester, iconNamed('heart_17.svg'), 16.6667, 15.2917);
        expect(
          iconColor(tester, 'heart_17.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        final material = tester.widget<Material>(
          find
              .ancestor(
                of: iconNamed('heart_17.svg'),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(material.color, AppColors.surfaceCard);
        expect(material.shape, const CircleBorder());
      },
    );

    testWidgets(
      'the play button has the shadow of a floating card, the heart none',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        BoxDecoration around(String icon) =>
            decorationAround(tester, iconNamed(icon));
        expect(around('play_14.svg').boxShadow, AppShadows.floating);
        expect(around('heart_17.svg').boxShadow, isNull);
      },
    );

    testWidgets(
      'a tap calls the function of the button; with none nothing happens',
      (tester) async {
        var hearts = 0;
        var plays = 0;
        await tester.pumpWidget(
          cardPage(_card(onHeart: () => hearts++, onPlay: () => plays++)),
        );

        await tester.tap(find.byType(InkWell).first);
        await tester.tap(find.byType(InkWell).last);

        expect(hearts, 1);
        expect(plays, 1);

        await tester.pumpWidget(cardPage(_card()));
        await tester.tap(find.byType(InkWell).first);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a screen reader hears two buttons', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card()));

      for (final label in ['Like the song', 'Play']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(node.flagsCollection.isButton, isTrue, reason: label);
      }
      handle.dispose();
    });
  });

  group('more checks from the break run (4.13)', () {
    testWidgets(
      'with no progress given the line is empty and the times are 0:00 and '
      '0:30',
      (tester) async {
        await tester.pumpWidget(
          cardPage(const LiveRoomNowCard(title: 'x', artist: 'y')),
        );

        final fill = find
            .byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).color ==
                      AppColors.actionPrimary &&
                  (widget.decoration as BoxDecoration).borderRadius ==
                      BorderRadius.circular(999),
            )
            .first;
        expect(tester.getSize(fill).width, 0);
        expect(find.text('0:00'), findsOneWidget);
        expect(find.text('0:30'), findsOneWidget);
      },
    );

    testWidgets('the cyan part is as high as the line (8)', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final fill = find
          .byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).color ==
                    AppColors.actionPrimary &&
                (widget.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(999),
          )
          .first;
      expect(tester.getSize(fill).height, 8);
    });

    testWidgets(
      'the handle is a round dot of 12 at the end of the cyan part, in the '
      'middle of the line, with the light shadow',
      (tester) async {
        await tester.pumpWidget(cardPage(_card()));

        final handle = find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.actionPrimary &&
              (widget.decoration as BoxDecoration).boxShadow != null,
        );
        final rect = tester.getRect(handle.first);
        expect(rect.size, const Size(12, 12));
        expect(rect.right, closeTo(16 + 318 * 0.48, 0.01));
        expect(rect.center.dy, 290 + 4);
        expect(
          (tester.widget<DecoratedBox>(handle.first).decoration
                  as BoxDecoration)
              .boxShadow,
          AppShadows.subtle,
        );
      },
    );

    testWidgets('the glows are round', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      for (final index in [0, 1]) {
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find.descendant(
                        of: find.byType(ImageFiltered).at(index),
                        matching: find.byType(DecoratedBox),
                      ),
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.shape, BoxShape.circle);
      }
    });

    testWidgets('the disc has the shadow of a mini player and is round', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.shape == BoxShape.circle && d.boxShadow != null);
      expect(decoration.boxShadow, AppShadows.miniPlayer);
    });

    testWidgets('the stack of the cover does not cut the disc', (tester) async {
      await tester.pumpWidget(cardPage(_card()));

      final stack = tester.widget<Stack>(
        find
            .ancestor(
              of: find.byType(Image).first,
              matching: find.byType(Stack),
            )
            .first,
      );
      expect(stack.clipBehavior, Clip.none);
    });

    testWidgets('the music note of a song with no cover is 60 high', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(cover: null)));

      expectSize(tester, iconNamed('music_note_13.svg'), 40, 60);
    });

    testWidgets('the cover fills its square (cut at the sides, not squeezed)', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      expect(tester.widget<Image>(find.byType(Image).first).fit, BoxFit.cover);
    });

    testWidgets('the play button is cyan and round, with a shadow', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));

      final material = tester.widget<Material>(
        find
            .ancestor(
              of: iconNamed('play_14.svg'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(
        decorationAround(tester, iconNamed('play_14.svg')).shape,
        BoxShape.circle,
      );
      expect(
        decorationAround(tester, iconNamed('heart_17.svg')).shape,
        BoxShape.circle,
      );
    });

    testWidgets('a screen reader hears two buttons that are enabled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_card()));

      for (final label in ['Like the song', 'Play']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(
          node.flagsCollection.isEnabled.toBoolOrNull(),
          isTrue,
          reason: label,
        );
      }
      handle.dispose();
    });
  });

  group('the play button plays the preview (4.19)', () {
    testWidgets(
      'while the preview plays the button shows a pause of 14 in the page color, and says Pause',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(cardPage(_card(isPlaying: true)));

        expect(iconNamed('pause_14.svg'), findsOneWidget);
        expect(iconNamed('play_14.svg'), findsNothing);
        expectSize(tester, iconNamed('pause_14.svg'), 14, 14);
        expect(
          iconColor(tester, 'pause_14.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        expect(find.bySemanticsLabel('Pause'), findsOneWidget);
        expect(find.bySemanticsLabel('Play'), findsNothing);
        handle.dispose();
      },
    );

    testWidgets(
      'when it does not play the button shows a play, and says Play',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(cardPage(_card()));

        expect(iconNamed('play_14.svg'), findsOneWidget);
        expect(iconNamed('pause_14.svg'), findsNothing);
        expect(find.bySemanticsLabel('Play'), findsOneWidget);
        handle.dispose();
      },
    );

    testWidgets(
      'while the preview is fetched the button shows a small dark spinner and no icon',
      (tester) async {
        await tester.pumpWidget(cardPage(_card(isPreparing: true)));

        final spinner = find.descendant(
          of: find.byType(LiveRoomNowCard),
          matching: find.byType(CircularProgressIndicator),
        );
        expect(spinner, findsOneWidget);
        expectSize(tester, spinner, 16, 16);
        final indicator = tester.widget<CircularProgressIndicator>(spinner);
        expect(indicator.strokeWidth, 2);
        expect(indicator.color, AppColors.textOnPrimary);
        expect(iconNamed('play_14.svg'), findsNothing);
        expect(iconNamed('pause_14.svg'), findsNothing);
        // The spinner is in the middle of the round button of 48.
        final button = tester.getRect(
          find.ancestor(of: spinner, matching: find.byType(InkWell)).first,
        );
        expect(button.size, const Size(48, 48));
        expect(tester.getCenter(spinner), button.center);
      },
    );

    testWidgets('a tap on the button calls onPlay in each state', (
      tester,
    ) async {
      var plays = 0;
      for (final card in [
        _card(onPlay: () => plays++),
        _card(isPlaying: true, onPlay: () => plays++),
        _card(isPreparing: true, onPlay: () => plays++),
      ]) {
        await tester.pumpWidget(cardPage(card));
        await tester.tap(find.byType(InkWell).last);
      }

      expect(plays, 3);
    });
  });
  testWidgets(
    'a card made with no isPlaying and no isPreparing shows a play, no pause, no spinner',
    (tester) async {
      await tester.pumpWidget(
        cardPage(const LiveRoomNowCard(title: 'T', artist: 'A')),
      );

      expect(iconNamed('play_14.svg'), findsOneWidget);
      expect(iconNamed('pause_14.svg'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(LiveRoomNowCard),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
    },
  );

  group('in a live room (2026-11-18)', () {
    Widget live({bool isLive = true}) => LiveRoomNowCard(
      title: 'Daylight',
      artist: 'Harry Styles',
      cover: _cover,
      progress: 0.5,
      isLive: isLive,
      playButton: false,
      onHeart: () {},
    );

    testWidgets('there is no play button, and the badge LIVE is where it was', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(live()));

      expect(find.byType(LiveBadge), findsOneWidget);
      expect(iconNamed('play_14.svg'), findsNothing);
      expect(iconNamed('pause_14.svg'), findsNothing);
      // The heart is still there, at the right end.
      expect(iconNamed('heart_17.svg'), findsOneWidget);
      final card = tester.getRect(find.byType(LiveRoomNowCard));
      final heart = tester.getRect(iconNamed('heart_17.svg'));
      final badge = tester.getRect(find.byType(LiveBadge));
      expect(badge.left, card.left + 16);
      expect(heart.right, lessThan(card.right - 16));
    });

    testWidgets('the card keeps its height with or without the play button', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card()));
      final withButton = tester.getSize(find.byType(LiveRoomNowCard)).height;

      await tester.pumpWidget(cardPage(live()));
      final inRoom = tester.getSize(find.byType(LiveRoomNowCard)).height;

      expect(inRoom, withButton);
    });

    testWidgets(
      'a room that plays nothing has neither the button nor the badge',
      (tester) async {
        await tester.pumpWidget(cardPage(live(isLive: false)));

        expect(find.byType(LiveBadge), findsNothing);
        expect(iconNamed('play_14.svg'), findsNothing);
      },
    );

    testWidgets('a card that stands alone has its play button, as always', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_card(onPlay: () {})));

      expect(iconNamed('play_14.svg'), findsOneWidget);
      expect(find.byType(LiveBadge), findsNothing);
    });
  });
}

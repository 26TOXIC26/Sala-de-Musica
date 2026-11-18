import 'dart:ui' show Tristate;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/live_badge.dart';

// The card of the mini player (Figma `1:1058`): 350 x 64, the card color, corners of
// 12, 8 inside, 16 between the parts. The cover is 44, the text column is as wide as
// what is left, the round button is 44. The card starts at (20, 20) here.

Future<void> _open(
  WidgetTester tester, {
  String title = 'Sunset Flight',
  String artist = 'Arlo Parks & Ezra',
  String? artworkUrl,
  double progress = 0,
  bool isPlaying = false,
  bool isPreparing = false,
  VoidCallback? onPlayPause,
  VoidCallback? onTap,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: MiniPlayer(
                title: title,
                artist: artist,
                artworkUrl: artworkUrl,
                progress: progress,
                isPlaying: isPlaying,
                isPreparing: isPreparing,
                onPlayPause: onPlayPause ?? () {},
                onTap: onTap,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder _icon(String file) => find.byWidgetPredicate(
  (widget) =>
      widget is SvgPicture && widget.bytesLoader.toString().contains(file),
);

/// The cyan part of the line: its width tells how much was played.
Finder get _played => find.descendant(
  of: find.byType(FractionallySizedBox),
  matching: find.byType(ColoredBox),
);

void main() {
  setUpAll(loadAppFonts);

  group('the look (Figma 1:1058)', () {
    testWidgets('the card is 350 x 64, with the card color and corners of 12', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(MiniPlayer)),
        const Rect.fromLTWH(20, 20, 350, 64),
      );
      final card = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(MiniPlayer),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = card.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.miniPlayer);
    });

    testWidgets(
      'the cover is 44, 8 from the left and centered (10 from the top); '
      'the texts start 16 after it',
      (tester) async {
        await _open(tester, artworkUrl: 'https://example.com/cover.jpg');

        final cover = find.byType(TrackArtwork);
        expect(tester.getRect(cover), const Rect.fromLTWH(28, 30, 44, 44));
        expect(
          tester.widget<TrackArtwork>(cover).url,
          'https://example.com/cover.jpg',
        );
        expect(tester.getTopLeft(find.text('Sunset Flight')).dx, 88);
        expect(tester.getTopLeft(find.text('Arlo Parks & Ezra')).dx, 88);
      },
    );

    testWidgets('without a cover address it shows the music note', (
      tester,
    ) async {
      await _open(tester);

      expect(
        tester.widget<TrackArtwork>(find.byType(TrackArtwork)).url,
        isNull,
      );
      expect(_icon('music_note.svg'), findsOneWidget);
    });

    testWidgets('the title is Inter Semi Bold 14 (a line of 20, spacing 0.14); '
        'the artist is soft Inter Regular 12 (a line of 18, spacing 0.12)', (
      tester,
    ) async {
      await _open(tester);

      final title = tester.widget<Text>(find.text('Sunset Flight')).style!;
      expect(title.fontSize, 14);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.fontFamily, AppText.body14SemiBold.fontFamily);
      expect(title.height! * title.fontSize!, closeTo(20, 0.001));
      expect(title.letterSpacing, 0.14);
      expect(title.color, AppText.body14SemiBold.color);

      final artist = tester.widget<Text>(find.text('Arlo Parks & Ezra')).style!;
      expect(artist.fontSize, 12);
      expect(artist.fontWeight, FontWeight.w400);
      expect(artist.height! * artist.fontSize!, closeTo(18, 0.001));
      expect(artist.letterSpacing, 0.12);
      expect(artist.color, AppColors.textSoft);

      // Title at 8 (inside the card), artist at 28, the line at 52: 20 + 18 + 6 + 4.
      expect(tester.getRect(find.text('Sunset Flight')).top, 28);
      expect(tester.getRect(find.text('Arlo Parks & Ezra')).top, 48);
    });

    testWidgets(
      'the line is 4 high, 6 under the artist, the width of the texts, '
      'in the raised color',
      (tester) async {
        await _open(tester);

        final line = find
            .ancestor(of: _played, matching: find.byType(SizedBox))
            .first;
        expect(tester.getRect(line), const Rect.fromLTRB(88, 72, 302, 76));
        final track = tester.widget<ColoredBox>(
          find.ancestor(of: _played, matching: find.byType(ColoredBox)).first,
        );
        expect(track.color, AppColors.surfaceRaised);
        // The ends are round (the line is 4 high).
        final clip = tester.widget<ClipRRect>(
          find.ancestor(of: _played, matching: find.byType(ClipRRect)).first,
        );
        expect(clip.borderRadius, BorderRadius.circular(2));
        expect(
          tester.widget<ColoredBox>(_played).color,
          AppColors.actionPrimary,
        );
      },
    );

    testWidgets(
      'the round button is 44, cyan, at the right edge, with a glow',
      (tester) async {
        await _open(tester);

        final button = find.byType(InkWell).last;
        expect(tester.getRect(button), const Rect.fromLTWH(318, 30, 44, 44));
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find
                          .ancestor(
                            of: button,
                            matching: find.byType(DecoratedBox),
                          )
                          .first,
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.color, AppColors.actionPrimary);
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.boxShadow, AppShadows.playButtonGlow);
      },
    );

    testWidgets(
      'the icons are dark and 14: a hollow triangle at rest, two bars '
      'while it plays',
      (tester) async {
        await _open(tester);
        expect(_icon('play_14.svg'), findsOneWidget);
        expect(_icon('pause_14.svg'), findsNothing);
        expect(tester.getSize(_icon('play_14.svg')), const Size(14, 14));
        expect(
          tester.widget<SvgPicture>(_icon('play_14.svg')).colorFilter,
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );

        await _open(tester, isPlaying: true);
        expect(_icon('pause_14.svg'), findsOneWidget);
        expect(_icon('play_14.svg'), findsNothing);
        expect(tester.getSize(_icon('pause_14.svg')), const Size(14, 14));
        expect(
          tester.widget<SvgPicture>(_icon('pause_14.svg')).colorFilter,
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('while the preview is fetched the icon is a small dark spinner '
        'of 16', (tester) async {
      await _open(tester, isPreparing: true);

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.textOnPrimary);
      expect(
        tester.getSize(
          find
              .ancestor(
                of: find.byType(CircularProgressIndicator),
                matching: find.byType(SizedBox),
              )
              .first,
        ),
        const Size(16, 16),
      );
      expect(_icon('play_14.svg'), findsNothing);
      expect(_icon('pause_14.svg'), findsNothing);
    });
  });

  group('the progress line', () {
    // The line is 214 wide (350 - 8 - 44 - 16 - 16 - 44 - 8).
    for (final (progress, width) in [
      (0.0, 0.0),
      (0.42, 89.88),
      (0.5, 107.0),
      (1.0, 214.0),
      (1.7, 214.0),
      (-0.3, 0.0),
    ]) {
      testWidgets('a progress of $progress fills $width', (tester) async {
        await _open(tester, progress: progress);

        expect(tester.getSize(_played).width, closeTo(width, 0.01));
        expect(tester.getSize(_played).height, 4);
        // It grows from the left.
        expect(tester.getTopLeft(_played).dx, 88);
      });
    }
  });

  group('the words and the button', () {
    testWidgets('a long title and a long artist stay on one line each, with '
        '...; the card is still 64 high', (tester) async {
      await _open(
        tester,
        title: 'Harder, Better, Faster, Stronger (Alive 2007 Remastered)',
        artist: 'Daft Punk, Pharrell Williams and a very long list of names',
        isPlaying: true,
      );

      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        expect(text.maxLines, 1);
        expect(text.overflow, TextOverflow.ellipsis);
      }
      expect(tester.getSize(find.byType(MiniPlayer)), const Size(350, 64));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the lines are forced to 20 and 18, so a song in Arabic (drawn '
        'with another font of the phone, a line 1 pixel higher) cannot make the '
        'card overflow', (tester) async {
      await _open(tester, title: 'فين أ اسماعين؟', artist: 'الشاب خالد');

      final title = tester.widget<Text>(find.text('فين أ اسماعين؟'));
      final artist = tester.widget<Text>(find.text('الشاب خالد'));
      expect(title.strutStyle?.forceStrutHeight, isTrue);
      expect(title.strutStyle?.fontSize, 14);
      expect(title.strutStyle?.height, 20 / 14);
      expect(artist.strutStyle?.forceStrutHeight, isTrue);
      expect(artist.strutStyle?.fontSize, 12);
      expect(artist.strutStyle?.height, AppText.body12.height);
      expect(tester.getSize(find.byType(MiniPlayer)), const Size(350, 64));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tap on the round button calls onPlayPause (and only that '
        'one)', (tester) async {
      var taps = 0;
      await _open(tester, onPlayPause: () => taps++);

      await tester.tap(find.byType(InkWell).last);
      expect(taps, 1);

      // A tap on the card itself does nothing when there is no onTap.
      await tester.tapAt(const Offset(150, 52));
      expect(taps, 1);
    });

    testWidgets('a screen reader: the card, and the button as its own stop', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(
        find.bySemanticsLabel('Now playing: Sunset Flight, Arlo Parks & Ezra'),
        findsOneWidget,
      );
      // The card is a stop of its own, the size of the card, and it is not read as a
      // picture (the cover is left out, and so are the texts).
      final card = tester.getSemantics(
        find.bySemanticsLabel('Now playing: Sunset Flight, Arlo Parks & Ezra'),
      );
      expect(card.rect.size, const Size(350, 64));
      expect(card.getSemanticsData().flagsCollection.isImage, isFalse);
      expect(find.bySemanticsLabel('Play preview'), findsOneWidget);
      expect(find.bySemanticsLabel('Pause preview'), findsNothing);
      // The button is a stop of its own (its node is the 44 round button, not the
      // card).
      final node = tester.getSemantics(find.bySemanticsLabel('Play preview'));
      expect(node.rect.size, const Size(44, 44));
      final data = node.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.flagsCollection.isEnabled, Tristate.isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);

      await _open(tester, isPlaying: true);
      expect(find.bySemanticsLabel('Pause preview'), findsOneWidget);
      expect(find.bySemanticsLabel('Play preview'), findsNothing);

      await _open(tester, isPreparing: true);
      expect(find.bySemanticsLabel('Loading preview'), findsOneWidget);
      handle.dispose();
    });
  });

  group('a tap on the card (3.6)', () {
    testWidgets(
      'onTap is called by a tap on the cover, on the texts and on the '
      'line, and not by the round button',
      (tester) async {
        var cardTaps = 0;
        var buttonTaps = 0;
        await _open(
          tester,
          onTap: () => cardTaps++,
          onPlayPause: () => buttonTaps++,
        );

        await tester.tapAt(const Offset(50, 52));
        await tester.tapAt(const Offset(150, 40));
        await tester.tapAt(const Offset(150, 74));
        expect(cardTaps, 3);
        expect(buttonTaps, 0);

        await tester.tap(find.byType(InkWell).last);
        expect(buttonTaps, 1);
        expect(cardTaps, 3);
      },
    );

    testWidgets('the whole card reacts, to its corners of 12', (tester) async {
      var taps = 0;
      await _open(tester, onTap: () => taps++);

      // Just inside the 4 corners.
      for (final point in const [
        Offset(24, 24),
        Offset(366, 24),
        Offset(24, 80),
        Offset(366, 80),
      ]) {
        await tester.tapAt(point);
      }

      expect(taps, 4);
      final ink = tester.widget<InkWell>(find.byType(InkWell).first);
      expect(ink.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('a screen reader: the card is a button that opens Now Playing; '
        'the round button is still a stop of its own', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, onTap: () {});

      final card = tester.getSemantics(
        find.bySemanticsLabel('Now playing: Sunset Flight, Arlo Parks & Ezra'),
      );
      final data = card.getSemanticsData();
      expect(data.flagsCollection.isButton, isTrue);
      expect(data.hasAction(SemanticsAction.tap), isTrue);
      // The reader tells what a tap does.
      expect(card.hintOverrides?.onTapHint, 'Open Now Playing');
      expect(card.rect.size, const Size(350, 64));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Play preview')).rect.size,
        const Size(44, 44),
      );
      handle.dispose();
    });

    testWidgets(
      'without onTap the card is not a button and has no tap action',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);

        final card = tester.getSemantics(
          find.bySemanticsLabel(
            'Now playing: Sunset Flight, Arlo Parks & Ezra',
          ),
        );
        final data = card.getSemanticsData();
        expect(data.flagsCollection.isButton, isFalse);
        expect(data.hasAction(SemanticsAction.tap), isFalse);
        expect(card.hintOverrides?.onTapHint, isNull);
        handle.dispose();
      },
    );
  });

  group('the song of a live room (2026-11-18)', () {
    Future<void> openLive(WidgetTester tester, {VoidCallback? onTap}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 350,
                  child: MiniPlayer(
                    title: 'Sunset Flight',
                    artist: 'Arlo Parks',
                    isPlaying: true,
                    live: true,
                    onPlayPause: () {},
                    onTap: onTap,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'has the badge LIVE where the round button was, and no button',
      (tester) async {
        await openLive(tester);

        expect(find.byType(LiveBadge), findsOneWidget);
        // The card is the only thing that can be tapped: the round button is not there.
        expect(find.byType(InkWell), findsOneWidget);
        // The badge is at the right end of the card, in its middle.
        final card = tester.getRect(find.byType(MiniPlayer));
        final badge = tester.getRect(find.byType(LiveBadge));
        expect(card.right - badge.right, 8);
        expect(badge.center.dy, closeTo(card.center.dy, 0.5));
      },
    );

    testWidgets('the card still opens Now Playing', (tester) async {
      var opened = 0;
      await openLive(tester, onTap: () => opened++);

      await tester.tap(find.text('Sunset Flight'));

      expect(opened, 1);
    });

    testWidgets(
      'a song that is not of a room has the round button, as before',
      (tester) async {
        await _open(tester, isPlaying: true);

        expect(find.byType(LiveBadge), findsNothing);
        // The card and the round button.
        expect(find.byType(InkWell), findsNWidgets(2));
      },
    );
  });
}

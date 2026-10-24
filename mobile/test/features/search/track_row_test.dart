import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/track.dart';
import 'package:app/features/search/track_row.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The List row of the track search (Figma `17:49452`): 350 wide, 12 inside, the cover
// of 48, the texts 192 wide, the right column 62 wide. The row starts at (20, 20)
// here.

const _getLucky = Track(
  id: '1',
  title: 'Get Lucky',
  artist: 'Daft Punk',
  album: 'Random Access Memories',
  durationSec: 369,
  previewUrl: 'https://example.com/p.mp3',
);
const _oneMoreTime = Track(
  id: '2',
  title: 'One More Time',
  artist: 'Daft Punk',
  album: 'Discovery',
  durationSec: 320,
  previewUrl: 'https://example.com/p.mp3',
);
const _harder = Track(
  id: '3',
  title: 'Harder, Better, Faster, Stronger',
  artist: 'Daft Punk',
  album: 'Discovery',
  durationSec: 225,
  previewUrl: 'https://example.com/p.mp3',
);

Future<void> _open(
  WidgetTester tester,
  Track track, {
  bool isAdded = false,
  bool isAdding = false,
  bool isPlaying = false,
  bool isPreparing = false,
  VoidCallback? onPlay,
  VoidCallback? onAdd,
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
              child: TrackRow(
                track: track,
                isAdded: isAdded,
                isAdding: isAdding,
                isPlaying: isPlaying,
                isPreparing: isPreparing,
                onPlay: onPlay,
                onAdd: onAdd,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('a long artist and album go to a second line: 108 high', (
      tester,
    ) async {
      await _open(tester, _getLucky);

      expect(
        _rect(tester, find.byType(TrackRow)),
        const Rect.fromLTWH(20, 20, 350, 108),
      );
    });

    testWidgets('Added with one line each: 90 high', (tester) async {
      await _open(tester, _oneMoreTime, isAdded: true);

      expect(tester.getSize(find.byType(TrackRow)).height, 90);
    });

    testWidgets('a long title goes to a second line: 112 high', (tester) async {
      await _open(tester, _harder);

      expect(tester.getSize(find.byType(TrackRow)).height, 112);
    });

    testWidgets('the row has the text field color and corners of 12', (
      tester,
    ) async {
      await _open(tester, _getLucky);

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(TrackRow),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('the cover is 48, 12 from the left, in the middle of the row', (
      tester,
    ) async {
      await _open(tester, _getLucky);

      // (108 - 48) / 2 = 30 under the top of the row.
      expect(
        _rect(tester, find.byType(TrackArtwork)),
        const Rect.fromLTWH(32, 50, 48, 48),
      );
    });

    testWidgets(
      'the texts start 12 after the cover and are 192 wide; 4 apart',
      (tester) async {
        await _open(tester, _getLucky);

        final title = _rect(tester, find.text('Get Lucky'));
        final album = _rect(
          tester,
          find.text('Daft Punk · Random Access Memories'),
        );
        final length = _rect(tester, find.text('6:09'));
        expect(title.left, 92);
        expect(title.top, 32);
        expect(title.height, 22);
        expect(album.left, 92);
        expect(album.top, 58);
        expect(album.height, 36);
        expect(album.width, lessThanOrEqualTo(192));
        expect(length.top, 98);
        expect(length.height, 18);
      },
    );

    testWidgets(
      'the texts: title Semi Bold 14, the other two Body/12 in soft',
      (tester) async {
        await _open(tester, _getLucky);

        final title = tester.widget<Text>(find.text('Get Lucky')).style!;
        expect(title.fontSize, 14);
        expect(title.fontWeight, FontWeight.w600);
        expect(title.color, AppColors.textPrimary);
        for (final text in ['Daft Punk · Random Access Memories', '6:09']) {
          final style = tester.widget<Text>(find.text(text)).style!;
          expect(style.fontSize, 12);
          expect(style.color, AppColors.textSoft);
        }
      },
    );

    testWidgets('the play button is 36, round, the chip color, at the right '
        '(16 from the edge), 16 from the top of the 76 high column', (
      tester,
    ) async {
      await _open(tester, _getLucky);

      final play = find.bySemanticsLabel('Play preview of Get Lucky');
      expect(play, findsOneWidget);
      final circle = find.descendant(
        of: find.byType(TrackRow),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SizedBox && widget.width == 36 && widget.height == 36,
        ),
      );
      // The column is 62 wide and ends 12 from the edge: 370 - 12 - 62 = 296; the
      // button is in its middle: 296 + 13 = 309. 108 - 76 = 32, so 16 under the top.
      expect(_rect(tester, circle), const Rect.fromLTWH(309, 36, 36, 36));
    });

    testWidgets('the play button is a circle in the chip color', (
      tester,
    ) async {
      await _open(tester, _getLucky, onPlay: () {});

      final material = tester.widget<Material>(
        find
            .descendant(
              of: find.bySemanticsLabel('Play preview of Get Lucky'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.surfaceChip);
      expect(material.shape, isA<CircleBorder>());
    });

    testWidgets('the play triangle is 16 and cyan', (tester) async {
      await _open(tester, _getLucky);

      final icon = find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('play_16.svg'),
      );
      expect(tester.getSize(icon), const Size(16, 16));
      expect(
        tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
    });

    testWidgets('Add is 8 under the play button: 48 x 32, the outline look', (
      tester,
    ) async {
      await _open(tester, _getLucky);

      final add = find.widgetWithText(SmallPillButton, 'Add');
      expect(tester.getSize(add).height, 32);
      expect(tester.getSize(add).width, closeTo(48, 1.5));
      // 36 + 8 under the top of the column (36).
      expect(tester.getTopLeft(add).dy, 80);
      expect(tester.widget<SmallPillButton>(add).kind, SmallPillKind.outline);
    });

    testWidgets('Added: a green check of 12 and the text, in the middle of the '
        'column, instead of the button', (tester) async {
      await _open(tester, _oneMoreTime, isAdded: true);

      expect(find.byType(SmallPillButton), findsNothing);
      final text = find.text('Added');
      expect(text, findsOneWidget);
      final style = tester.widget<Text>(text).style!;
      expect(style.color, AppColors.statusSuccess);
      expect(style.fontWeight, FontWeight.w500);
      expect(tester.getSize(text).height, 15);
      final check = find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('check.svg'),
      );
      expect(tester.getSize(check), const Size(12, 12));
      expect(
        tester.widget<SvgPicture>(check).colorFilter,
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      // The check and the text are 3 apart, and together in the middle of the 62.
      final pill = tester.getRect(check).expandToInclude(tester.getRect(text));
      expect(tester.getRect(text).left - tester.getRect(check).right, 3);
      expect(pill.center.dx, closeTo(20 + 350 - 12 - 31, 0.6));
    });
  });

  group('what the buttons do', () {
    testWidgets('the play button calls onPlay', (tester) async {
      var played = 0;
      await _open(tester, _getLucky, onPlay: () => played++);

      await tester.tap(find.bySemanticsLabel('Play preview of Get Lucky'));
      await tester.pump();

      expect(played, 1);
    });

    testWidgets('Add calls onAdd, and not onPlay', (tester) async {
      var added = 0;
      var played = 0;
      await _open(
        tester,
        _getLucky,
        onAdd: () => added++,
        onPlay: () => played++,
      );

      await tester.tap(find.text('Add'));
      await tester.pump();

      expect(added, 1);
      expect(played, 0);
    });

    Finder playOpacity() => find.ancestor(
      of: find.byWidgetPredicate(
        (widget) =>
            widget is SvgPicture &&
            widget.bytesLoader.toString().contains('play_16.svg'),
      ),
      matching: find.byType(Opacity),
    );

    testWidgets('no onPlay (no preview): the play button is pale and does '
        'nothing', (tester) async {
      await _open(tester, _getLucky);

      expect(tester.widget<Opacity>(playOpacity()).opacity, 0.4);
      await tester.tap(playOpacity(), warnIfMissed: false);
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('with onPlay the play button is at full strength', (
      tester,
    ) async {
      await _open(tester, _getLucky, onPlay: () {});

      expect(tester.widget<Opacity>(playOpacity()).opacity, 1);
    });

    testWidgets('isAdding: Add is pale and does nothing (the backend is adding '
        'the song)', (tester) async {
      var added = 0;
      await _open(tester, _getLucky, isAdding: true, onAdd: () => added++);

      expect(
        tester.widget<SmallPillButton>(find.byType(SmallPillButton)).onPressed,
        isNull,
      );
      await tester.tap(find.text('Add'), warnIfMissed: false);
      await tester.pump();
      expect(added, 0);
    });

    testWidgets('not isAdding: Add works', (tester) async {
      var added = 0;
      await _open(tester, _getLucky, onAdd: () => added++);

      await tester.tap(find.text('Add'));
      await tester.pump();

      expect(added, 1);
    });

    testWidgets('no onAdd: the Add button is disabled (pale)', (tester) async {
      await _open(tester, _getLucky);

      expect(
        tester.widget<SmallPillButton>(find.byType(SmallPillButton)).onPressed,
        isNull,
      );
    });
  });

  group('the play button while a preview plays (3.3)', () {
    Finder icon(String file) => find.byWidgetPredicate(
      (widget) =>
          widget is SvgPicture && widget.bytesLoader.toString().contains(file),
    );

    testWidgets('at rest: the triangle, "Play preview of ..."', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _getLucky, onPlay: () {});

      expect(icon('play_16.svg'), findsOneWidget);
      expect(icon('pause_16.svg'), findsNothing);
      expect(
        find.bySemanticsLabel('Play preview of Get Lucky'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('playing: two bars (a pause icon of 16, cyan), "Pause preview '
        'of ..."', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _getLucky, isPlaying: true, onPlay: () {});

      expect(icon('pause_16.svg'), findsOneWidget);
      expect(icon('play_16.svg'), findsNothing);
      expect(tester.getSize(icon('pause_16.svg')), const Size(16, 16));
      expect(
        tester.widget<SvgPicture>(icon('pause_16.svg')).colorFilter,
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
      expect(
        find.bySemanticsLabel('Pause preview of Get Lucky'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Play preview of Get Lucky'), findsNothing);
      handle.dispose();
    });

    testWidgets('being fetched: a small cyan spinner of 16 in place of the '
        'icon, "Loading preview of ..."', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _getLucky, isPreparing: true, onPlay: () {});

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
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
      expect(icon('play_16.svg'), findsNothing);
      expect(icon('pause_16.svg'), findsNothing);
      expect(
        find.bySemanticsLabel('Loading preview of Get Lucky'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('the button is 36 whatever it shows', (tester) async {
      for (final (playing, preparing) in [
        (false, false),
        (true, false),
        (false, true),
      ]) {
        await _open(
          tester,
          _getLucky,
          isPlaying: playing,
          isPreparing: preparing,
          onPlay: () {},
        );
        expect(tester.getSize(find.byType(TrackRow)).height, 108);
        final circle = find.descendant(
          of: find.byType(TrackRow),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox && widget.width == 36 && widget.height == 36,
          ),
        );
        expect(tester.getSize(circle), const Size(36, 36));
      }
    });

    testWidgets('a tap while it plays calls onPlay (the controller pauses)', (
      tester,
    ) async {
      var taps = 0;
      await _open(tester, _getLucky, isPlaying: true, onPlay: () => taps++);

      await tester.tap(find.bySemanticsLabel('Pause preview of Get Lucky'));
      await tester.pump();

      expect(taps, 1);
    });
  });

  group('for a screen reader', () {
    testWidgets('the row says the title, the artist and album, and the length; '
        'the two buttons are their own stops', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _getLucky, onPlay: () {}, onAdd: () {});

      expect(
        find.bySemanticsLabel(
          'Get Lucky, Daft Punk · Random Access Memories, 6:09',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Play preview of Get Lucky'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Add'), findsOneWidget);
      handle.dispose();
    });

    testWidgets(
      'the row is not a button: the play button and Add are their own '
      'stops',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, _getLucky, onPlay: () {}, onAdd: () {});

        expect(
          tester.getSemantics(
            find.bySemanticsLabel(
              'Get Lucky, Daft Punk · Random Access Memories, 6:09',
            ),
          ),
          isNot(isSemantics(isButton: true)),
        );
        expect(
          find.bySemanticsLabel('Play preview of Get Lucky'),
          findsOneWidget,
        );
        // Each button is its own node, with only its own name (not "Get Lucky, ...
        // Add").
        for (final name in ['Play preview of Get Lucky', 'Add']) {
          final node = tester.getSemantics(find.bySemanticsLabel(name));
          expect(node.label, name);
          expect(node, isSemantics(isButton: true));
        }
        handle.dispose();
      },
    );

    testWidgets('an added song says Added in its label (once)', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _oneMoreTime, isAdded: true, onPlay: () {});

      expect(
        find.bySemanticsLabel(
          'One More Time, Daft Punk · Discovery, 5:20, Added',
        ),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Added'), findsNothing);
      expect(find.bySemanticsLabel('Add'), findsNothing);
      handle.dispose();
    });

    testWidgets('the play button is a button, and enabled only with onPlay', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _getLucky, onPlay: () {});
      expect(
        tester.getSemantics(find.bySemanticsLabel('Play preview of Get Lucky')),
        isSemantics(
          label: 'Play preview of Get Lucky',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );

      await _open(tester, _getLucky);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Play preview of Get Lucky')),
        isSemantics(
          label: 'Play preview of Get Lucky',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
    });
  });

  testWidgets('a very long title and album end with "…" (2 lines at most)', (
    tester,
  ) async {
    await _open(
      tester,
      Track(
        id: '9',
        title: 'Very long title ' * 20,
        artist: 'Artist',
        album: 'Very long album ' * 20,
        durationSec: 61,
      ),
    );

    for (final text in tester.widgetList<Text>(
      find.descendant(of: find.byType(TrackRow), matching: find.byType(Text)),
    )) {
      if (text.data != null && text.data!.startsWith('Very long')) {
        expect(text.maxLines, 2);
        expect(text.overflow, TextOverflow.ellipsis);
      }
    }
    expect(tester.takeException(), isNull);
    expect(find.text('1:01'), findsOneWidget);
  });
}

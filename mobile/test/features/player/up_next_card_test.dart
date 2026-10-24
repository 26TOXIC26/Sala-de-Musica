import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/player/up_next_card.dart';
import 'package:app/shared/widgets/track_artwork.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The card *Up next in queue* (Figma `1:2031`): 350 x 88, 8 inside; the title line is
// 20 high; the row of the song is 334 x 52 with the cover of 40 and a pill of 24. The
// card starts at (20, 20) here.

const _borderline = NowPlayingNext(
  title: 'Borderline',
  artist: 'Kadhja Bonet',
  votes: 24,
  queueSize: 14,
);

Future<void> _open(
  WidgetTester tester, {
  NowPlayingNext next = _borderline,
  VoidCallback? onViewQueue,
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
              child: UpNextCard(next: next, onViewQueue: onViewQueue),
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

/// The row of the song: 334 wide, in the text field color.
Finder get _songRow => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color == AppColors.surfaceTextField,
);

void main() {
  setUpAll(loadAppFonts);

  group('the card (Figma 1:2031)', () {
    testWidgets(
      '350 x 88, the chip color, corners of 12, the floating shadow',
      (tester) async {
        await _open(tester, onViewQueue: () {});

        expect(
          tester.getRect(find.byType(UpNextCard)),
          const Rect.fromLTWH(20, 20, 350, 88),
        );
        final card = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(UpNextCard),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = card.decoration as BoxDecoration;
        expect(decoration.color, AppColors.surfaceChip);
        expect(decoration.borderRadius, BorderRadius.circular(12));
        expect(decoration.boxShadow, AppShadows.floating);
      },
    );

    testWidgets(
      'UP NEXT IN QUEUE is the label style in soft, 4 from the left',
      (tester) async {
        await _open(tester, onViewQueue: () {});

        final rect = tester.getRect(find.text('UP NEXT IN QUEUE'));
        expect(rect.left, 20 + 8 + 4);
        expect(rect.height, 16);
        // The line of 20 starts 8 under the top: the label is in the middle of it.
        expect(rect.center.dy, 28 + 10);
        final style = tester.widget<Text>(find.text('UP NEXT IN QUEUE')).style!;
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.6);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets(
      'View Queue (14) is cyan Inter Medium 12 with an arrow of 9.33, '
      'at the right',
      (tester) async {
        await _open(tester, onViewQueue: () {});

        final text = tester.getRect(find.text('View Queue (14)'));
        final arrow = tester.getRect(_icon('arrow_right_9.svg'));
        final style = tester.widget<Text>(find.text('View Queue (14)')).style!;
        expect(style.color, AppColors.actionPrimary);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.24);
        expect(text.height, 16);
        expect(arrow.left - text.right, 2);
        expect(arrow.right, 20 + 350 - 8);
        expect(arrow.width, closeTo(9.3333, 0.001));
        expect(
          tester.widget<SvgPicture>(_icon('arrow_right_9.svg')).colorFilter,
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('the song row is 334 x 52 under the title, corners of 8', (
      tester,
    ) async {
      await _open(tester, onViewQueue: () {});

      expect(tester.getRect(_songRow), const Rect.fromLTWH(28, 48, 334, 52));
      expect(
        (tester.widget<DecoratedBox>(_songRow).decoration as BoxDecoration)
            .borderRadius,
        BorderRadius.circular(8),
      );
    });

    testWidgets('the cover is 40 (corners of 8), 8 from the left, 4 under the '
        'top of the row', (tester) async {
      await _open(
        tester,
        next: const NowPlayingNext(
          title: 'Borderline',
          artist: 'Kadhja Bonet',
          artworkUrl: 'https://example.com/cover.jpg',
          votes: 24,
          queueSize: 14,
        ),
        onViewQueue: () {},
      );

      final cover = find.byType(TrackArtwork);
      expect(tester.getRect(cover), const Rect.fromLTWH(36, 52, 40, 40));
      expect(
        tester.widget<TrackArtwork>(cover).url,
        'https://example.com/cover.jpg',
      );
      expect(tester.widget<TrackArtwork>(cover).radius, 8);
      final shadow = tester.widget<DecoratedBox>(
        find.ancestor(of: cover, matching: find.byType(DecoratedBox)).first,
      );
      expect((shadow.decoration as BoxDecoration).boxShadow, AppShadows.subtle);
    });

    testWidgets('the texts: Borderline (Semi Bold 14, line 20), Kadhja Bonet '
        '(12, soft, line 18), 12 after the cover', (tester) async {
      await _open(tester, onViewQueue: () {});

      final title = tester.getRect(find.text('Borderline'));
      final artist = tester.getRect(find.text('Kadhja Bonet'));
      expect(title.left, 36 + 40 + 12);
      expect(artist.left, title.left);
      expect(title.height, 20);
      expect(artist.height, 18);
      expect(artist.top, title.bottom);
      final titleStyle = tester.widget<Text>(find.text('Borderline')).style!;
      expect(titleStyle.fontWeight, FontWeight.w600);
      expect(titleStyle.fontSize, 14);
      expect(titleStyle.letterSpacing, 0.14);
      final artistStyle = tester.widget<Text>(find.text('Kadhja Bonet')).style!;
      expect(artistStyle.fontSize, 12);
      expect(artistStyle.color, AppColors.textSoft);
      expect(artistStyle.letterSpacing, 0.12);
    });

    testWidgets(
      'the votes pill is 24 high, cyan at 20%, with a thumb of 12 and '
      'the number',
      (tester) async {
        await _open(tester, onViewQueue: () {});

        final pill = find.ancestor(
          of: find.text('24'),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is DecoratedBox &&
                widget.decoration is BoxDecoration &&
                (widget.decoration as BoxDecoration).borderRadius ==
                    BorderRadius.circular(12),
          ),
        );
        final rect = tester.getRect(pill.first);
        expect(rect.height, 24);
        // 10 + thumb 12.25 + 4 + the number + 10; 8 from the right of the row.
        expect(rect.right, closeTo(28 + 334 - 8, 0.001));
        final decoration =
            tester.widget<DecoratedBox>(pill.first).decoration as BoxDecoration;
        expect(decoration.color!.a, closeTo(0.20, 0.005));
        expect(
          decoration.color!.toARGB32() & 0xFFFFFF,
          AppColors.actionPrimary.toARGB32() & 0xFFFFFF,
        );
        final thumb = tester.getRect(_icon('thumb_up_12.svg'));
        expect(thumb.left - rect.left, 10);
        expect(thumb.width, closeTo(12.25, 0.001));
        expect(
          tester.widget<SvgPicture>(_icon('thumb_up_12.svg')).colorFilter,
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        expect(tester.getRect(find.text('24')).left - thumb.right, 4);
        final style = tester.widget<Text>(find.text('24')).style!;
        expect(style.color, AppColors.actionPrimary);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.letterSpacing, 0.24);
      },
    );
  });

  group('what is given', () {
    testWidgets('no onViewQueue: no link and no arrow', (tester) async {
      await _open(tester);

      expect(find.textContaining('View Queue'), findsNothing);
      expect(_icon('arrow_right_9.svg'), findsNothing);
      expect(find.text('UP NEXT IN QUEUE'), findsOneWidget);
    });

    testWidgets('the link says how many songs wait, and a tap calls it', (
      tester,
    ) async {
      var taps = 0;
      await _open(
        tester,
        next: const NowPlayingNext(
          title: 'Borderline',
          artist: 'Kadhja Bonet',
          votes: 3,
          queueSize: 2,
        ),
        onViewQueue: () => taps++,
      );

      await tester.tap(find.text('View Queue (2)'));

      expect(taps, 1);
    });

    testWidgets('no cover address: the music note', (tester) async {
      await _open(tester);

      expect(
        tester.widget<TrackArtwork>(find.byType(TrackArtwork)).url,
        isNull,
      );
      expect(_icon('music_note.svg'), findsOneWidget);
    });

    testWidgets('a long title and a long artist stay on one line, and the card '
        'keeps its height', (tester) async {
      await _open(
        tester,
        next: const NowPlayingNext(
          title: 'Harder, Better, Faster, Stronger (Alive 2007 Remastered)',
          artist: 'Daft Punk, Pharrell Williams and a very long list of names',
          votes: 1234,
          queueSize: 99,
        ),
        onViewQueue: () {},
      );

      expect(tester.getSize(find.byType(UpNextCard)), const Size(350, 88));
      // The long texts stop 12 before the pill of the votes.
      final pill = tester.getRect(find.text('1234')).left - 10 - 4 - 12.25;
      expect(
        tester.getRect(find.textContaining('Harder, Better')).right,
        closeTo(pill - 12, 0.01),
      );
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets(
    'a screen reader: the link is a button, the song is one sentence',
    (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, onViewQueue: () {});

      final link = tester.getSemantics(
        find.bySemanticsLabel('View Queue (14)'),
      );
      expect(link.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(
        find.bySemanticsLabel('Borderline, Kadhja Bonet, 24 votes'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Kadhja Bonet'), findsNothing);
      handle.dispose();
    },
  );
}

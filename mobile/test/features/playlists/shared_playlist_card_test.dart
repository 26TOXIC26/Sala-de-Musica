import 'dart:convert';

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// A playlist of *Shared With You* (mini phase 5.5): Figma `1:2253`, 350 x 135. 16 inside; the
// picture of 64 and, 16 after it, the title with the three dots, the line *Curated by...*
// and the green pill; the numbers at the right, 4 from the edge.

final _pixel = MemoryImage(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA'
    '60e6kgAAAABJRU5ErkJggg==',
  ),
);

Widget _card({
  String title = 'Brooklyn Loft Crate',
  String curator = 'Julian K.',
  int? collaborators = 3,
  bool everyoneCanEdit = true,
  String metrics = '54 tracks · 3h 12m',
  ImageProvider? thumbnail,
  VoidCallback? onTap,
  VoidCallback? onMenu,
}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: SharedPlaylistCard(
        title: title,
        curatorName: curator,
        collaborators: collaborators,
        everyoneCanEdit: everyoneCanEdit,
        metricsText: metrics,
        thumbnail: thumbnail ?? _pixel,
        onTap: onTap,
        onMenu: onMenu,
      ),
    ),
  );
}

/// The line *Curated by...* (a rich text).
Finder _curated() => find.textContaining('Curated by', findRichText: true);

void main() {
  setUpAll(loadAppFonts);

  group('SharedPlaylistCard', () {
    testWidgets('is 350 x 135', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(SharedPlaylistCard)),
        const Rect.fromLTWH(0, 0, 350, 135),
      );
    });

    testWidgets('without the green pill the card is shorter: 124', (
      tester,
    ) async {
      await tester.pumpWidget(_card(everyoneCanEdit: false));

      expect(find.text('Everyone can edit'), findsNothing);
      // The top part is as high as the picture (64): 16 + 64 + 12 + 16 + 16.
      expect(tester.getSize(find.byType(SharedPlaylistCard)).height, 124);
    });

    testWidgets('has the chip color, corners of 12 and a very light shadow', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final decoration = decorationAround(
        tester,
        find.text('Brooklyn Loft Crate'),
      );
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.subtle);
    });

    testWidgets('the picture is 64 x 64, 16 from the edge, in the middle of '
        'the top part (75 high)', (tester) async {
      await tester.pumpWidget(_card());

      final picture = tester.getRect(find.byType(Image));
      expect(picture, const Rect.fromLTWH(16, 21.5, 64, 64));
      expect(tester.widget<Image>(find.byType(Image)).fit, BoxFit.cover);
    });

    testWidgets('the picture has corners of 8, the card color, and the cyan '
        'at 5 percent over it', (tester) async {
      await tester.pumpWidget(_card());

      final clip = tester.widget<ClipRRect>(
        find
            .descendant(
              of: find.byType(SharedPlaylistCard),
              matching: find.byType(ClipRRect),
            )
            .first,
      );
      expect(clip.borderRadius, BorderRadius.circular(8));
      final colors = tester
          .widgetList<ColoredBox>(
            find.descendant(
              of: find.byType(ClipRRect),
              matching: find.byType(ColoredBox),
            ),
          )
          .map((box) => box.color)
          .toList();
      expect(colors, [
        AppColors.surfaceCard,
        AppColors.actionPrimary.withValues(alpha: 0.05),
      ]);
    });

    testWidgets('the title is 16 after the picture, 24 high, in the middle of '
        'the 32 of the first row', (tester) async {
      await tester.pumpWidget(_card());

      final title = tester.getRect(find.text('Brooklyn Loft Crate'));
      expect(title.left, 96);
      expect(title.top, 20);
      expect(title.height, 24);
      final style = styleOf(tester, 'Brooklyn Loft Crate');
      expect(style.fontFamily, AppText.title18.fontFamily);
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(24 / 18, 0.0001));
      expect(style.letterSpacing, -0.09);
    });

    testWidgets('the three dots: 32 x 32 at the right end of the first row', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(
          find
              .ancestor(
                of: iconNamed('dots_13.svg'),
                matching: find.byType(SizedBox),
              )
              .first,
        ),
        const Rect.fromLTWH(302, 16, 32, 32),
      );
      expectSize(tester, iconNamed('dots_13.svg'), 13.3333, 3.33333);
      final center = tester.getRect(iconNamed('dots_13.svg')).center;
      expect(center.dx, closeTo(318, 0.001));
      expect(center.dy, closeTo(32, 0.001));
      expect(
        iconColor(tester, 'dots_13.svg'),
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('the line: under the first row, 18 high, the name in the main '
        'color and medium', (tester) async {
      await tester.pumpWidget(_card());

      final line = tester.getRect(_curated());
      expect(line.left, 96);
      expect(line.top, 48);
      expect(line.height, 18);
      final text = tester.widget<RichText>(_curated());
      // `Text.rich` puts our span inside the span of the default style.
      final root = (text.text as TextSpan).children!.single as TextSpan;
      final spans = root.children!.cast<TextSpan>();
      expect(spans.map((span) => span.text).toList(), [
        'Curated by ',
        'Julian K.',
        ' · 3 collaborators',
      ]);
      expect(root.style!.color, AppColors.textSoft);
      expect(root.style!.fontSize, 12);
      expect(root.style!.letterSpacing, 0.12);
      expect(spans[1].style!.color, AppColors.textPrimary);
      expect(spans[1].style!.fontWeight, FontWeight.w500);
      expect(spans[1].style!.fontSize, 12);
      expect(spans[1].style!.letterSpacing, 0.12);
      expect(spans[0].style, isNull);
      expect(spans[2].style, isNull);
    });

    testWidgets('one collaborator is written in the singular; none given '
        'hides the end', (tester) async {
      await tester.pumpWidget(_card(collaborators: 1));
      expect(
        find.textContaining(' · 1 collaborator', findRichText: true),
        findsOneWidget,
      );
      expect(
        find.textContaining('collaborators', findRichText: true),
        findsNothing,
      );

      await tester.pumpWidget(_card(collaborators: null));
      expect(
        find.textContaining('collaborator', findRichText: true),
        findsNothing,
      );
      expect(
        find.textContaining('Julian K.', findRichText: true),
        findsOneWidget,
      );
    });

    testWidgets('the green pill: 4 under the line, the green colors, 8 and 2 '
        'inside', (tester) async {
      await tester.pumpWidget(_card());

      final pill = find.ancestor(
        of: find.text('Everyone can edit'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              (widget.decoration as BoxDecoration).color ==
                  AppColors.surfaceSuccessDeep,
        ),
      );
      final rect = tester.getRect(pill);
      expect(rect.left, 96);
      expect(rect.top, 70);
      // 4 above and under the line of 16.5: Figma says 21 (the line is rounded up).
      expect(rect.height, 21);
      expect(
        tester.getRect(find.text('Everyone can edit')).left - rect.left,
        8,
      );
      expect(
        (tester.widget<DecoratedBox>(pill).decoration as BoxDecoration)
            .borderRadius,
        BorderRadius.circular(999),
      );
      final style = styleOf(tester, 'Everyone can edit');
      expect(style.color, AppColors.textSuccessSoft);
      expect(style.fontSize, 11);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(1.5, 0.0001));
    });

    testWidgets('the numbers are at the right, 4 from the edge, 16 high, 12 '
        'under the top part', (tester) async {
      await tester.pumpWidget(_card());

      final numbers = tester.getRect(find.text('54 tracks · 3h 12m'));
      expect(numbers.right, 330);
      expect(numbers.top, 103);
      expect(numbers.height, 16);
      final style = styleOf(tester, '54 tracks · 3h 12m');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.color, AppColors.textSoft);
      expect(style.height, closeTo(16 / 14, 0.0001));
      expect(style.letterSpacing, 0.28);
    });

    testWidgets('a long title, line and numbers are cut and nothing '
        'overflows', (tester) async {
      await tester.pumpWidget(
        _card(
          title: 'Title ' * 40,
          curator: 'Name ' * 40,
          metrics: '12345 tracks · ' * 10,
        ),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.text('Title ' * 40)).height, 24);
      expect(
        tester.widget<Text>(find.text('Title ' * 40)).overflow,
        TextOverflow.ellipsis,
      );
      expect(
        tester.widget<RichText>(_curated()).overflow,
        TextOverflow.ellipsis,
      );
      expect(tester.getSize(_curated()).height, 18);
      expect(
        tester.widget<Text>(find.text('12345 tracks · ' * 10)).overflow,
        TextOverflow.ellipsis,
      );
      expect(tester.getSize(find.text('12345 tracks · ' * 10)).height, 16);
      // The three dots stay at the right end.
      expect(tester.getRect(iconNamed('dots_13.svg')).center.dx, 318);
    });
  });

  group('the picture', () {
    testWidgets('no picture: the music note', (tester) async {
      await tester.pumpWidget(
        cardPage(
          const Align(
            alignment: Alignment.topLeft,
            child: SharedPlaylistCard(
              title: 'T',
              curatorName: 'C',
              metricsText: 'M',
            ),
          ),
        ),
      );

      expect(find.byType(Image), findsNothing);
      expect(
        tester.getRect(find.byType(EventCoverPlaceholder)),
        const Rect.fromLTWH(16, 16, 64, 64),
      );
      expectSize(tester, iconNamed('music_note_13.svg'), 13.3333, 20);
    });
  });

  group('the taps', () {
    testWidgets('a tap on the title calls onTap; the three dots call onMenu '
        'only', (tester) async {
      var taps = 0;
      var menus = 0;
      await tester.pumpWidget(
        _card(onTap: () => taps++, onMenu: () => menus++),
      );

      await tester.tap(find.text('Brooklyn Loft Crate'));
      expect([taps, menus], [1, 0]);
      await tester.tap(iconNamed('dots_13.svg'));
      expect([taps, menus], [1, 1]);
    });

    testWidgets(
      'the three dots that do nothing yet take their tap: the card does not '
      'hear it',
      (tester) async {
        var taps = 0;
        await tester.pumpWidget(_card(onTap: () => taps++));

        await tester.tap(iconNamed('dots_13.svg'));
        await tester.pump();

        expect(taps, 0);
      },
    );

    testWidgets('the ripple of a tap has the corners of the card (12)', (
      tester,
    ) async {
      await tester.pumpWidget(_card(onTap: () {}));

      final inkWell = tester.widget<InkWell>(
        find.ancestor(
          of: find.text('Brooklyn Loft Crate'),
          matching: find.byType(InkWell),
        ),
      );
      expect(inkWell.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('with nothing given, a tap does nothing', (tester) async {
      await tester.pumpWidget(_card());

      await tester.tap(find.text('Brooklyn Loft Crate'));
      await tester.tap(iconNamed('dots_13.svg'));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(
        find.ancestor(
          of: find.text('Brooklyn Loft Crate'),
          matching: find.byType(InkWell),
        ),
        findsNothing,
      );
    });

    testWidgets('a screen reader hears the card as a button, and the three '
        'dots apart with the name of the playlist', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(onTap: () {}, onMenu: () {}));

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('More options for Brooklyn Loft Crate'),
        ),
        isSemantics(
          label: 'More options for Brooklyn Loft Crate',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
      );
      final card = tester.getSemantics(
        find.bySemanticsLabel(
          RegExp('Brooklyn Loft Crate.*54 tracks', dotAll: true),
        ),
      );
      expect(card.flagsCollection.isButton, isTrue);
      expect(card.label, contains('Curated by Julian K.'));
      expect(card.label, isNot(contains('More options')));
      handle.dispose();
    });
  });
}

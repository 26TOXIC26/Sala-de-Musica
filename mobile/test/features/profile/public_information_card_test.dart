import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/public_information_card.dart';
import 'package:app/shared/widgets/genre_chip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from "Section - LEVEL 1: Public Information" of Figma
// (`1:1630`): 350 wide, 16 inside, 8 between the parts: the title row (38), the
// bio box, the numbers (not drawn: the app has no data for them) and the genres.

const _bio =
    '“Sound designer & selector based in Brooklyn. Curating late night vinyl '
    '& democratic listening sessions.”';
const _genres = ['Soul', 'Neo-Psychedelia', 'Japanese City Pop', 'Deep House'];

Widget _page({String bio = _bio, List<String> genres = _genres}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 350,
          child: PublicInformationCard(bio: bio, genres: genres),
        ),
      ),
    ),
  );
}

Finder get _card => find.byType(PublicInformationCard);

/// The rect of [finder] inside the card (the card is at 0, 0 of the page).
Rect _rect(WidgetTester tester, Finder finder) => tester.getRect(finder);

Finder get _bioBox => find.byWidgetPredicate(
  (widget) =>
      widget is DecoratedBox &&
      widget.decoration is BoxDecoration &&
      (widget.decoration as BoxDecoration).color == AppColors.surfaceTextField,
);

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
    testWidgets('is 350 wide and 249.75 high (Figma: 307.75, with the row of '
        'numbers that is not drawn: 50 and 8 of space)', (tester) async {
      await tester.pumpWidget(_page());

      // 16 + row 38 + 8 + bio 83.75 + 8 + genres 80 + 16.
      expect(tester.getSize(_card).width, 350);
      expect(tester.getSize(_card).height, closeTo(249.75, 0.01));
    });

    testWidgets('has the chip color, round corners of 12 and the two shadows '
        'of the cards', (tester) async {
      await tester.pumpWidget(_page());

      final box = tester.widget<DecoratedBox>(
        find.descendant(of: _card, matching: find.byType(DecoratedBox)).first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceChip);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });

    testWidgets('has no row of numbers (rooms, crates, followers): the app has '
        'no data for them', (tester) async {
      await tester.pumpWidget(_page());

      expect(find.text('Rooms Hosted'), findsNothing);
      expect(find.text('Shared Crates'), findsNothing);
      expect(find.text('Followers'), findsNothing);
    });
  });

  group('the title row', () {
    testWidgets('the globe is in a dark square of 28, at (16, 21): the middle '
        'of the row of 38', (tester) async {
      await tester.pumpWidget(_page());

      final square = tester.getRect(
        find
            .ancestor(
              of: find.byWidgetPredicate(
                (widget) =>
                    widget is SvgPicture &&
                    widget.bytesLoader.toString().contains('globe.svg'),
              ),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(square, const Rect.fromLTWH(16, 21, 28, 28));
    });

    testWidgets('the square is dark grey with round corners of 8', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final square = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byWidgetPredicate(
                (widget) =>
                    widget is SvgPicture &&
                    widget.bytesLoader.toString().contains('globe.svg'),
              ),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = square.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceRaised);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      // The globe itself is cyan.
      final globe = tester.widget<SvgPicture>(
        find.byWidgetPredicate(
          (widget) =>
              widget is SvgPicture &&
              widget.bytesLoader.toString().contains('globe.svg'),
        ),
      );
      expect(
        globe.colorFilter,
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
    });

    testWidgets('the title and its small line are 4 after the square', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final title = _rect(tester, find.text('Public Information'));
      final line = _rect(
        tester,
        find.text('Broadcasted to all listeners & rooms'),
      );
      expect(title.left, 48);
      expect(title.top, 16);
      expect(title.height, 20);
      expect(line.left, 48);
      expect(line.top, 36);
      expect(line.height, 18);
    });

    testWidgets('the title is Inter Semi Bold 14 — 20 (tracking 0.14), the '
        'line is Inter Regular 12 — 18 in the soft color', (tester) async {
      await tester.pumpWidget(_page());

      final title = tester.widget<Text>(find.text('Public Information')).style!;
      expect(title.fontFamily, AppText.bodyFont);
      expect(title.fontSize, 14);
      expect(title.fontWeight, FontWeight.w600);
      expect(title.height, closeTo(20 / 14, 0.001));
      expect(title.letterSpacing, 0.14);
      expect(title.color, AppColors.textPrimary);
      final line = tester
          .widget<Text>(find.text('Broadcasted to all listeners & rooms'))
          .style!;
      expect(line.fontSize, 12);
      expect(line.fontWeight, FontWeight.w400);
      expect(line.height, closeTo(18 / 12, 0.001));
      expect(line.letterSpacing, 0.12);
      expect(line.color, AppColors.textSoft);
    });

    testWidgets('the pill Public is 72 x 20, on the right, 16 from the edge', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final label = _rect(tester, find.text('Public'));
      final pill = tester.getRect(
        find
            .ancestor(
              of: find.text('Public'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(pill.height, 20);
      expect(pill.right, 334);
      expect(pill.width, closeTo(72, 1.5));
      expect(pill.center.dy, 16 + 19, reason: 'the middle of the row of 38');
      // 10 at the sides, an eye of 11 and 4 before the text.
      expect(label.right, closeTo(pill.right - 10, 0.01));
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.text('Public'),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceRaised);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      final eye = tester.getRect(
        find.byWidgetPredicate(
          (widget) =>
              widget is SvgPicture &&
              widget.bytesLoader.toString().contains('eye_small.svg'),
        ),
      );
      expect(eye.size, const Size(11, 7.5));
      expect(label.left - eye.right, 4);
    });

    testWidgets('a title that is too long does not push the pill out', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(240, 600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 240,
                child: PublicInformationCard(bio: _bio, genres: _genres),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Public'), findsOneWidget);
    });
  });

  group('the bio', () {
    testWidgets('is in a dark box with round corners of 8, 8 under the row', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final box = tester.getRect(_bioBox);
      // 16 + row 38 + 8 = 62.
      expect(box.left, 16);
      expect(box.top, 62);
      expect(box.width, 318);
      expect(
        (tester.widget<DecoratedBox>(_bioBox).decoration as BoxDecoration)
            .borderRadius,
        BorderRadius.circular(8),
      );
    });

    testWidgets('the text is Inter Regular 14 — 22.75 in 3 lines (69 high: a '
        'line is rounded up to 23, in Figma too), 8 inside the box and 6.75 '
        'under its top', (tester) async {
      await tester.pumpWidget(_page());

      final box = tester.getRect(_bioBox);
      final text = tester.getRect(find.text(_bio));
      expect(text.left, box.left + 8);
      expect(text.top, closeTo(box.top + 6.75, 0.01));
      // 3 lines of 23, then 8 under them: 6.75 + 69 + 8 = 83.75, like Figma.
      expect(text.height, closeTo(69, 0.01));
      expect(box.bottom - text.bottom, closeTo(8, 0.01));
      expect(box.height, closeTo(83.75, 0.01));
      final style = tester.widget<Text>(find.text(_bio)).style!;
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.height, closeTo(22.75 / 14, 0.001));
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('a long bio makes the box taller (nothing is cut)', (
      tester,
    ) async {
      await tester.pumpWidget(_page(bio: '$_bio $_bio $_bio'));

      expect(tester.takeException(), isNull);
      expect(tester.getRect(_bioBox).height, greaterThan(83.75));
    });
  });

  group('the genres', () {
    testWidgets('the small title is 4 + 8 under the bio, then 6, then the '
        'chips', (tester) async {
      await tester.pumpWidget(_page());

      final bioBox = tester.getRect(_bioBox);
      final label = _rect(tester, find.text('Signature Genre Palette'));
      expect(label.left, 16);
      expect(label.top, closeTo(bioBox.bottom + 8 + 4, 0.01));
      expect(label.height, 16);
      final style = tester
          .widget<Text>(find.text('Signature Genre Palette'))
          .style!;
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textSoft);

      final soul = _rect(tester, find.widgetWithText(GenreChip, 'Soul'));
      expect(soul.left, 16);
      expect(soul.top, closeTo(label.bottom + 6, 0.01));
    });

    testWidgets('all the chips of the list are there, 3 on the first line and '
        'the last one under them (as in Figma)', (tester) async {
      await tester.pumpWidget(_page());

      for (final genre in _genres) {
        expect(find.widgetWithText(GenreChip, genre), findsOneWidget);
      }
      final first = _rect(tester, find.widgetWithText(GenreChip, 'Soul'));
      final third = _rect(
        tester,
        find.widgetWithText(GenreChip, 'Japanese City Pop'),
      );
      final last = _rect(tester, find.widgetWithText(GenreChip, 'Deep House'));
      expect(third.top, first.top);
      expect(last.top, first.bottom + 6);
      expect(last.left, 16);
    });

    testWidgets('a person with no genre has the title and no chip', (
      tester,
    ) async {
      await tester.pumpWidget(_page(genres: const []));

      expect(find.text('Signature Genre Palette'), findsOneWidget);
      expect(find.byType(GenreChip), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}

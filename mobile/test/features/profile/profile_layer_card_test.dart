import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/profile_layer_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The frame of the 3 cards of the Profile page ("LEVEL 1", "LEVEL 2" and "LEVEL
// 3" of the Figma frame `1:1569`): 350 wide, 16 inside, the title row, and the
// parts under it 8 apart. The cards themselves are tested in their own files.

const _icon = LayerIcon(
  asset: 'assets/icons/users.svg',
  color: AppColors.textSuccessSoft,
  background: AppColors.surfaceSuccessDeep,
  size: Size(22.39, 28),
);

const _pill = LayerPill(
  label: 'Pill',
  iconAsset: 'assets/icons/lock_small.svg',
  background: AppColors.surfaceSuccessDeep,
  foreground: AppColors.textSuccessSoft,
);

Widget _page({
  String title = 'A title',
  String subtitle = 'A small line',
  Widget pill = _pill,
  LayerIcon icon = _icon,
  List<Widget> children = const [],
  double width = 350,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: ProfileLayerCard(
            icon: icon,
            title: title,
            subtitle: subtitle,
            pill: pill,
            children: children,
          ),
        ),
      ),
    ),
  );
}

Finder get _card => find.byType(ProfileLayerCard);

void main() {
  setUpAll(loadAppFonts);

  group('the card', () {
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

    testWidgets('has 16 pixels inside, and puts the parts under the title row '
        '8 apart', (tester) async {
      await tester.pumpWidget(
        _page(
          children: const [
            SizedBox(key: Key('one'), height: 30),
            SizedBox(key: Key('two'), height: 40),
          ],
        ),
      );

      final one = tester.getRect(find.byKey(const Key('one')));
      final two = tester.getRect(find.byKey(const Key('two')));
      // The title row is 38 high here (a title of 20 and a line of 18).
      expect(one, const Rect.fromLTWH(16, 16 + 38 + 8, 318, 30));
      expect(two.top, one.bottom + 8);
      expect(two.height, 40);
      expect(tester.getSize(_card).height, 16 + 38 + 8 + 30 + 8 + 40 + 16);
    });

    testWidgets('without parts it is only the title row and the 16 around it', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      expect(tester.getSize(_card), const Size(350, 16 + 38 + 16));
    });
  });

  group('the title row', () {
    testWidgets('the icon square has the size that it is given, in the middle '
        'of the row', (tester) async {
      await tester.pumpWidget(_page());

      final square = tester.getRect(
        find
            .ancestor(
              of: find.byType(SvgPicture).first,
              matching: find.byType(SizedBox),
            )
            .first,
      );
      // The row is 38 high; a square of 28 has 5 above it.
      expect(square, const Rect.fromLTWH(16, 21, 22.39, 28));
      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: find.byType(SvgPicture).first,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceSuccessDeep);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      final icon = tester.widget<SvgPicture>(find.byType(SvgPicture).first);
      expect(icon.bytesLoader.toString(), contains('users.svg'));
      expect(
        icon.colorFilter,
        const ColorFilter.mode(AppColors.textSuccessSoft, BlendMode.srcIn),
      );
    });

    testWidgets('a higher square (32) is also in the middle of a row of 56', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          subtitle: 'A small line that is too long to stay on one single line',
          icon: const LayerIcon(
            asset: 'assets/icons/vault.svg',
            color: AppColors.textOnPrimary,
            background: AppColors.statusWarning,
            size: Size(22.88, 32),
          ),
        ),
      );

      // 16 + a row of 56 + 16. The line takes 2 lines (36), the square is 12
      // under the top of the row.
      expect(tester.getSize(_card).height, 16 + 56 + 16);
      final square = tester.getRect(
        find
            .ancestor(
              of: find.byType(SvgPicture).first,
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(square.top, 16 + 12);
      expect(square.height, 32);
    });

    testWidgets('the title and the small line are 4 after the square: Inter '
        'Semi Bold 14 — 20 and Inter Regular 12 — 18', (tester) async {
      await tester.pumpWidget(_page());

      final title = tester.getRect(find.text('A title'));
      final line = tester.getRect(find.text('A small line'));
      expect(title.left, closeTo(16 + 22.39 + 4, 0.01));
      expect(title.top, 16);
      expect(title.height, 20);
      expect(line.left, title.left);
      expect(line.top, 36);
      expect(line.height, 18);
      final titleStyle = tester.widget<Text>(find.text('A title')).style!;
      expect(titleStyle.fontFamily, AppText.bodyFont);
      expect(titleStyle.fontSize, 14);
      expect(titleStyle.fontWeight, FontWeight.w600);
      expect(titleStyle.height, closeTo(20 / 14, 0.001));
      expect(titleStyle.letterSpacing, 0.14);
      final lineStyle = tester.widget<Text>(find.text('A small line')).style!;
      expect(lineStyle.fontSize, 12);
      expect(lineStyle.fontWeight, FontWeight.w400);
      expect(lineStyle.height, closeTo(18 / 12, 0.001));
      expect(lineStyle.letterSpacing, 0.12);
      expect(lineStyle.color, AppColors.textSoft);
    });

    testWidgets('the small line takes at most 2 lines, then "…"', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          subtitle:
              'A small line that is much much much much much much much much '
              'much much much much much too long for two lines of this width',
        ),
      );

      final line = tester.widget<Text>(find.textContaining('A small line'));
      expect(line.maxLines, 2);
      expect(line.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(_card).height, 16 + 56 + 16);
    });

    testWidgets('a title that is too long ends with "…" on one line', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          title: 'A title that is far too long for the room that it has here',
        ),
      );

      final title = tester.widget<Text>(find.textContaining('A title that'));
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the pill is on the right, 16 from the edge, in the middle of '
        'the row', (tester) async {
      await tester.pumpWidget(_page());

      final pill = tester.getRect(find.byType(LayerPill));
      expect(pill.right, 334);
      expect(pill.height, 20);
      expect(pill.center.dy, 16 + 19);
    });
  });

  group('LayerPill', () {
    testWidgets('is 20 high: 10 at the sides, 2 above and below, the icon and '
        'the text 4 apart, in the colors that it is given', (tester) async {
      await tester.pumpWidget(_page());

      final pill = tester.getRect(find.byType(LayerPill));
      final icon = tester.getRect(
        find.descendant(
          of: find.byType(LayerPill),
          matching: find.byType(SvgPicture),
        ),
      );
      final text = tester.getRect(find.text('Pill'));
      expect(pill.height, 20);
      expect(icon.left - pill.left, 10);
      expect(icon.size, const Size(8, 10.5));
      expect(text.left - icon.right, 4);
      expect(pill.right - text.right, 10);
      expect(text.height, 16);

      final decoration =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(LayerPill),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(decoration.color, AppColors.surfaceSuccessDeep);
      expect(decoration.borderRadius, BorderRadius.circular(999));
      final style = tester.widget<Text>(find.text('Pill')).style!;
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textSuccessSoft);
      expect(
        tester
            .widget<SvgPicture>(
              find.descendant(
                of: find.byType(LayerPill),
                matching: find.byType(SvgPicture),
              ),
            )
            .colorFilter,
        const ColorFilter.mode(AppColors.textSuccessSoft, BlendMode.srcIn),
      );
    });

    testWidgets('has no shadow by default, and the light shadow when asked', (
      tester,
    ) async {
      BoxDecoration decorationOf(WidgetTester tester) =>
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: find.byType(LayerPill),
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;

      await tester.pumpWidget(_page());
      expect(decorationOf(tester).boxShadow, isNull);

      await tester.pumpWidget(
        _page(
          pill: const LayerPill(
            label: 'Pill',
            iconAsset: 'assets/icons/lock_small.svg',
            background: AppColors.statusWarning,
            foreground: AppColors.textOnPrimary,
            shadow: true,
          ),
        ),
      );
      expect(decorationOf(tester).boxShadow, AppShadows.subtle);
    });
  });

  group('ProfileTextBox', () {
    testWidgets('is a dark box with round corners of 8, with Inter Regular 14 '
        '— 22.75 inside it', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 318, child: ProfileTextBox('A note')),
            ),
          ),
        ),
      );

      final box = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(ProfileTextBox),
          matching: find.byType(DecoratedBox),
        ),
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(8));
      final text = tester.getRect(find.text('A note'));
      // 8 at the left, 6.75 above, one line of 23 and 8 under it.
      expect(text.left, 8);
      expect(text.top, closeTo(6.75, 0.01));
      expect(
        tester.getSize(find.byType(ProfileTextBox)).height,
        closeTo(6.75 + 23 + 8, 0.01),
      );
      final style = tester.widget<Text>(find.text('A note')).style!;
      expect(style.fontSize, 14);
      expect(style.height, closeTo(22.75 / 14, 0.001));
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('an empty text (or only spaces) shows the sentence that it is '
        'given, in the muted color', (tester) async {
      for (final text in ['', '   ', '\n']) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.dark,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 318,
                  child: ProfileTextBox(text, emptyText: 'No note yet.'),
                ),
              ),
            ),
          ),
        );

        expect(find.text('No note yet.'), findsOneWidget, reason: '"$text"');
        expect(
          tester.widget<Text>(find.text('No note yet.')).style!.color,
          AppColors.textMuted,
        );
      }
    });

    testWidgets('an empty text with no sentence leaves the box empty (one line '
        'high)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(width: 318, child: ProfileTextBox('')),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(ProfileTextBox)).height,
        closeTo(6.75 + 23 + 8, 0.01),
      );
    });
  });
}

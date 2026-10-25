import 'dart:ui';

import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/events/review_action_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The bar at the bottom of the review page (mini phase 4.11). The numbers come from the
// Figma frame "Music Room — Create Room Review" (`1:286`), bar `1:473`: 390 wide, 12
// above, 16 under, 20 on the sides; a sentence, 8, then the buttons of 48.

const _note = 'Launching puts the room in Events for everyone.';

Widget _bar({
  String note = _note,
  VoidCallback? onEdit,
  VoidCallback? onLaunch,
}) {
  // The bar is 390 wide, at the bottom of a phone of 390 x 300.
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 390,
          child: ReviewActionBar(
            note: note,
            onEdit: onEdit ?? () {},
            onLaunch: onLaunch,
          ),
        ),
      ),
    ),
  );
}

Finder _editButton() {
  return find.ancestor(of: find.text('Edit'), matching: find.byType(InkWell));
}

Finder _launchButton() {
  return find.ancestor(
    of: find.text('Launch Room & Open Queue'),
    matching: find.byType(InkWell),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'is 390 wide and 102 high with a sentence of one line (12, 18, 8, 48, '
    '16)',
    (tester) async {
      await tester.pumpWidget(_bar());

      expect(
        tester.getRect(find.byType(ReviewActionBar)),
        const Rect.fromLTWH(0, 0, 390, 102),
      );
    },
  );

  testWidgets('with a sentence of two lines it is 120 high, like Figma', (
    tester,
  ) async {
    await tester.pumpWidget(
      _bar(
        note: 'Launching immediately broadcasts to everyone near this room tonight.',
      ),
    );

    expect(tester.getSize(find.byType(ReviewActionBar)).height, 120);
  });

  group('the sentence', () {
    testWidgets(
      'is in the middle, Inter Regular 12, a line of 18, tracking 0.12, '
      'soft',
      (tester) async {
        await tester.pumpWidget(_bar());

        final rect = tester.getRect(find.text(_note));
        expect(rect.top, 12);
        expect(rect.height, 18);
        expect(rect.center.dx, closeTo(195 + 3, 3));
        final style = styleOf(tester, _note);
        expect(style.fontWeight, FontWeight.w400);
        expect(style.fontSize, 12);
        expect(style.height, closeTo(18 / 12, 0.001));
        expect(style.letterSpacing, 0.12);
        expect(style.color, AppColors.textSoft);
        expect(
          tester.widget<Text>(find.text(_note)).textAlign,
          TextAlign.center,
        );
      },
    );

    testWidgets('has a green dot of 5.7 x 6 on its left', (tester) async {
      await tester.pumpWidget(_bar());

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dot, findsOneWidget);
      final rect = tester.getRect(dot);
      expect(rect.width, closeTo(5.73, 0.001));
      expect(rect.height, 6);
      expect(rect.center.dy, closeTo(12 + 9, 0.01));
      expect(rect.right, lessThan(tester.getRect(find.text(_note)).left));
      expect(
        (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
        AppColors.statusSuccess,
      );
    });
  });

  group('the Edit button', () {
    testWidgets('is 20 from the left, 8 under the sentence, 48 high', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final rect = tester.getRect(_editButton());
      expect(rect.left, 20);
      expect(rect.top, 12 + 18 + 8);
      expect(rect.height, 48);
    });

    testWidgets(
      'is as wide as its content: 17, an arrow of 12, 6, the word, 17',
      (tester) async {
        await tester.pumpWidget(_bar());

        final rect = tester.getRect(_editButton());
        final arrow = tester.getRect(iconNamed('arrow_left_12.svg'));
        final word = tester.getRect(find.text('Edit'));
        expect(arrow.left - rect.left, 17);
        expect(arrow.size, const Size(12, 12));
        expect(word.left - arrow.right, 6);
        expect(rect.right - word.right, 17);
        // Figma: 77 wide (the word is 25).
        expect(rect.width, closeTo(77, 2));
      },
    );

    testWidgets(
      'has the chip color, corners of 12 and a thin line of the raised '
      'color at 30 percent',
      (tester) async {
        await tester.pumpWidget(_bar());

        final material = tester.widget<Material>(
          find
              .ancestor(of: _editButton(), matching: find.byType(Material))
              .first,
        );
        expect(material.color, AppColors.surfaceChip);
        final shape = material.shape! as RoundedRectangleBorder;
        expect(shape.borderRadius, BorderRadius.circular(12));
        expect(shape.side.width, 1);
        expect(
          shape.side.color,
          AppColors.surfaceRaised.withValues(alpha: 0.3),
        );
      },
    );

    testWidgets(
      'the word is Inter Medium 14, a line of 20, tracking -0.35, and the '
      'arrow is in the main text color',
      (tester) async {
        await tester.pumpWidget(_bar());

        final style = styleOf(tester, 'Edit');
        expect(style.fontWeight, FontWeight.w500);
        expect(style.fontSize, 14);
        expect(style.height, closeTo(20 / 14, 0.001));
        expect(style.letterSpacing, -0.35);
        expect(style.color, AppColors.textPrimary);
        expect(
          iconColor(tester, 'arrow_left_12.svg'),
          const ColorFilter.mode(AppColors.textPrimary, BlendMode.srcIn),
        );
      },
    );

    testWidgets('a tap calls onEdit', (tester) async {
      var taps = 0;
      await tester.pumpWidget(_bar(onEdit: () => taps++));

      await tester.tap(find.text('Edit'));

      expect(taps, 1);
    });
  });

  group('the Launch button', () {
    testWidgets(
      'takes the rest of the row: 8 after Edit, to 20 from the right edge, '
      '48 high',
      (tester) async {
        await tester.pumpWidget(_bar());

        final edit = tester.getRect(_editButton());
        final launch = tester.getRect(_launchButton());
        expect(launch.left, edit.right + 8);
        expect(launch.right, 390 - 20);
        expect(launch.top, edit.top);
        expect(launch.height, 48);
        // Figma: 265 wide, from 105.
        expect(launch.width, closeTo(265, 2));
      },
    );

    testWidgets('is cyan with corners of 12 and the glow of the page', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final material = tester.widget<Material>(
        find
            .ancestor(of: _launchButton(), matching: find.byType(Material))
            .first,
      );
      expect(material.color, AppColors.actionPrimary);
      expect(material.borderRadius, BorderRadius.circular(12));
      final glow =
          tester
                  .widget<DecoratedBox>(
                    find
                        .ancestor(
                          of: _launchButton(),
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      final shadow = glow.boxShadow!.single;
      expect(shadow.offset, const Offset(0, 4));
      expect(shadow.color.a, closeTo(0.35, 0.005));
    });

    testWidgets(
      'the words are Plus Jakarta SemiBold 16, a line of 24, tracking -0.45, '
      'in the page color; the arrow is 13.3',
      (tester) async {
        await tester.pumpWidget(_bar());

        final style = styleOf(tester, 'Launch Room & Open Queue');
        expect(style.fontFamily, AppText.titleFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 16);
        expect(style.height, closeTo(24 / 16, 0.001));
        expect(style.letterSpacing, -0.45);
        expect(style.color, AppColors.textOnPrimary);
        final arrow = iconNamed('arrow_right_12.svg');
        expectSize(tester, arrow, 13.3333, 13.3333);
        expect(
          iconColor(tester, 'arrow_right_12.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        final word = tester.getRect(find.text('Launch Room & Open Queue'));
        // 8 between the words and the arrow; the words have 8 on each side.
        expect(tester.getRect(arrow).left - word.right, 16);
      },
    );

    testWidgets('a tap calls onLaunch; with none a tap does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_bar(onLaunch: () => taps++));
      await tester.tap(find.text('Launch Room & Open Queue'));
      expect(taps, 1);

      await tester.pumpWidget(_bar());
      await tester.tap(find.text('Launch Room & Open Queue'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the words can be changed', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: ReviewActionBar(
              note: _note,
              onEdit: () {},
              launchLabel: 'Go live',
            ),
          ),
        ),
      );

      expect(find.text('Go live'), findsOneWidget);
    });
  });

  group('the bar itself', () {
    testWidgets('is the page color at 95 percent over a blur of 12', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final filter = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filter.filter, ImageFilter.blur(sigmaX: 12, sigmaY: 12));
      final color = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(BackdropFilter),
              matching: find.byType(ColoredBox),
            )
            .first,
      );
      expect(color.color, AppColors.backgroundPage.withValues(alpha: 0.95));
    });

    testWidgets('has a shadow above it: 0 -4 10 at 40 percent black', (
      tester,
    ) async {
      await tester.pumpWidget(_bar());

      final decoration = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.boxShadow?.single.offset == const Offset(0, -4));
      expect(decoration.boxShadow!.single.color.a, closeTo(0.4, 0.005));
    });

    testWidgets(
      'keeps the home bar of the phone free: the padding under the buttons '
      'grows by it',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(padding: EdgeInsets.only(bottom: 34)),
            child: _bar(),
          ),
        );

        expect(tester.getSize(find.byType(ReviewActionBar)).height, 102 + 34);
      },
    );
  });

  testWidgets('a screen reader hears the two buttons', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_bar());

    final edit = tester.getSemantics(find.bySemanticsLabel('Edit'));
    final launch = tester.getSemantics(
      find.bySemanticsLabel('Launch Room & Open Queue'),
    );
    expect(edit.flagsCollection.isButton, isTrue);
    expect(launch.flagsCollection.isButton, isTrue);
    handle.dispose();
  });

  group('more checks from the break run (4.11)', () {
    testWidgets('a sentence of two lines fills the row: the dot is 4 from the padding, '
        'the text has 9.66 on each side', (tester) async {
      const note =
          'Launching immediately broadcasts to everyone near this room tonight.';
      await tester.pumpWidget(_bar(note: note));

      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(tester.getRect(dot).left, 20 + 4);
      final text = tester.getRect(find.text(note));
      expect(text.left, closeTo(24 + 5.73 + 6 + 9.66, 0.01));
      expect(text.right, closeTo(390 - 20 - 4 - 9.66, 0.01));
    });

    testWidgets('the two buttons are enabled for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_bar());

      for (final label in ['Edit', 'Launch Room & Open Queue']) {
        final node = tester.getSemantics(find.bySemanticsLabel(label));
        expect(
          node.flagsCollection.isEnabled.toBoolOrNull(),
          isTrue,
          reason: label,
        );
      }
      handle.dispose();
    });

    testWidgets('the Edit button has the light shadow', (tester) async {
      await tester.pumpWidget(_bar());

      final box = tester
          .widgetList<DecoratedBox>(
            find.ancestor(
              of: _editButton(),
              matching: find.byType(DecoratedBox),
            ),
          )
          .first;
      expect((box.decoration as ShapeDecoration).shadows, AppShadows.subtle);
    });

    testWidgets(
      'the words and the arrow of Launch are in the middle of the button',
      (tester) async {
        await tester.pumpWidget(_bar());

        final launch = tester.getRect(_launchButton());
        final word = tester.getRect(find.text('Launch Room & Open Queue'));
        final arrow = tester.getRect(iconNamed('arrow_right_12.svg'));
        final middle = ((word.left - 8) + arrow.right) / 2;
        expect(middle, closeTo(launch.center.dx, 0.5));
      },
    );

    testWidgets('a long text of Launch stays on one line', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 390,
                child: ReviewActionBar(
                  note: _note,
                  onEdit: () {},
                  launchLabel: 'A very long label for the big button ' * 3,
                ),
              ),
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(
        find.textContaining('A very long label'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(
        tester.getRect(find.textContaining('A very long label')).height,
        24,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('busy and problem (4.12)', () {
    Widget busyBar({
      bool busy = true,
      bool error = false,
      String note = _note,
      VoidCallback? onEdit,
      VoidCallback? onLaunch,
    }) {
      return MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 390,
              child: ReviewActionBar(
                note: note,
                noteIsError: error,
                isBusy: busy,
                onEdit: onEdit ?? () {},
                onLaunch: onLaunch,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets(
      'busy: a small spinner of 13.3 in the page color takes the place of '
      'the arrow, and the words stay',
      (tester) async {
        await tester.pumpWidget(busyBar());

        final spinner = find.byType(CircularProgressIndicator);
        expect(spinner, findsOneWidget);
        expectSize(tester, spinner, 13.3333, 13.3333);
        final indicator = tester.widget<CircularProgressIndicator>(spinner);
        expect(indicator.color, AppColors.textOnPrimary);
        expect(indicator.strokeWidth, 2);
        expect(iconNamed('arrow_right_12.svg'), findsNothing);
        expect(find.text('Launch Room & Open Queue'), findsOneWidget);
        // 8 after the words, at the same place as the arrow was.
        final word = tester.getRect(find.text('Launch Room & Open Queue'));
        expect(tester.getRect(spinner).left - word.right, 16);
      },
    );

    testWidgets('not busy: no spinner and the arrow is there', (tester) async {
      await tester.pumpWidget(busyBar(busy: false));

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(iconNamed('arrow_right_12.svg'), findsOneWidget);
    });

    testWidgets('busy: a tap on Edit or on Launch does nothing', (
      tester,
    ) async {
      var edits = 0;
      var launches = 0;
      await tester.pumpWidget(
        busyBar(onEdit: () => edits++, onLaunch: () => launches++),
      );

      await tester.tap(find.text('Edit'));
      await tester.tap(find.text('Launch Room & Open Queue'));

      expect(edits, 0);
      expect(launches, 0);
    });

    testWidgets('not busy: both taps work', (tester) async {
      var edits = 0;
      var launches = 0;
      await tester.pumpWidget(
        busyBar(busy: false, onEdit: () => edits++, onLaunch: () => launches++),
      );

      await tester.tap(find.text('Edit'));
      await tester.tap(find.text('Launch Room & Open Queue'));

      expect(edits, 1);
      expect(launches, 1);
    });

    testWidgets(
      'busy: a screen reader hears two buttons that are not enabled',
      (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(busyBar());

        for (final label in ['Edit', 'Launch Room & Open Queue']) {
          final node = tester.getSemantics(find.bySemanticsLabel(label));
          expect(node.flagsCollection.isButton, isTrue, reason: label);
          expect(
            node.flagsCollection.isEnabled.toBoolOrNull(),
            isFalse,
            reason: label,
          );
        }
        handle.dispose();
      },
    );

    testWidgets('a problem: the sentence and the dot are in the error color', (
      tester,
    ) async {
      const problem = 'Ensure this field has no more than 200 characters.';
      await tester.pumpWidget(busyBar(busy: false, error: true, note: problem));

      expect(styleOf(tester, problem).color, AppColors.textError);
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(
        (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
        AppColors.textError,
      );
    });

    testWidgets('no problem: the sentence is soft and the dot is green', (
      tester,
    ) async {
      await tester.pumpWidget(busyBar(busy: false));

      expect(styleOf(tester, _note).color, AppColors.textSoft);
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(
        (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
        AppColors.statusSuccess,
      );
    });

    testWidgets('a long problem takes two lines and the bar grows', (
      tester,
    ) async {
      await tester.pumpWidget(
        busyBar(
          busy: false,
          error: true,
          note:
              'Ensure this field has no more than 200 characters, and try again '
              'in a moment please.',
        ),
      );

      expect(tester.getSize(find.byType(ReviewActionBar)).height, 120);
    });
  });
}

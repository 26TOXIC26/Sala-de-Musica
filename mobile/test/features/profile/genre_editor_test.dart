import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/genre_editor.dart';
import 'package:app/shared/widgets/dashed_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The block *Music taste* of the Edit profile page (Figma: "Music taste", "Add
// genre" and "Genre suggestions" in the frame `17:48919`): the label, the genres
// as chips with an "x", the dashed button, and the suggestions. The parts are 16
// apart, the chips 8. The chips only react when a callback is given.

Widget _page({
  List<String> genres = const ['Soul', 'Jazz'],
  List<String> suggestions = const ['House', 'Techno'],
  ValueChanged<String>? onRemove,
  ValueChanged<String>? onAdd,
  VoidCallback? onAddNew,
  double width = 318,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: GenreEditor(
            genres: genres,
            suggestions: suggestions,
            onRemove: onRemove,
            onAdd: onAdd,
            onAddNew: onAddNew,
          ),
        ),
      ),
    ),
  );
}

Finder _chip(String name) => find.widgetWithText(StatusPill, name);

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('the label, the chips, the dashed button, "Suggestions", the '
        'chips: 16 apart', (tester) async {
      await tester.pumpWidget(_page());

      // The label is 18 high.
      final label = tester.getRect(find.text('Music taste'));
      expect(label.topLeft, Offset.zero);
      expect(label.height, 18);
      // 18 + 16 = 34: the chips (26 high).
      expect(tester.getRect(_chip('Soul')).topLeft, const Offset(0, 34));
      expect(tester.getRect(_chip('Soul')).height, 26);
      // 34 + 26 + 16 = 76: the dashed button (38 high, all the width).
      expect(
        tester.getRect(find.byType(DashedButton)),
        const Rect.fromLTWH(0, 76, 318, 38),
      );
      // 76 + 38 + 16 = 130, and 130 + 18 + 16 = 164.
      expect(
        tester.getRect(find.text('Suggestions')).topLeft,
        const Offset(0, 130),
      );
      expect(tester.getRect(_chip('House')).topLeft, const Offset(0, 164));
      expect(tester.getSize(find.byType(GenreEditor)), const Size(318, 190));
    });

    testWidgets('the chips are 8 apart, and go to the next line when the '
        'line is full', (tester) async {
      await tester.pumpWidget(
        _page(
          genres: const ['Soul', 'Neo-Psychedelia', 'Japanese City Pop'],
          suggestions: const [],
        ),
      );

      final soul = tester.getRect(_chip('Soul'));
      final neo = tester.getRect(_chip('Neo-Psychedelia'));
      final pop = tester.getRect(_chip('Japanese City Pop'));
      expect(neo.left, closeTo(soul.right + 8, 0.01));
      expect(neo.top, soul.top);
      expect(pop.left, 0);
      expect(pop.top, soul.top + 26 + 8);
    });

    testWidgets('no genres: no chips and no gap for them', (tester) async {
      await tester.pumpWidget(_page(genres: const []));

      expect(tester.getRect(find.byType(DashedButton)).top, 34);
    });

    testWidgets('no suggestions: no "Suggestions" and nothing under the '
        'button', (tester) async {
      await tester.pumpWidget(_page(suggestions: const []));

      expect(find.text('Suggestions'), findsNothing);
      expect(tester.getSize(find.byType(GenreEditor)).height, 76 + 38);
    });

    testWidgets('a name that is very long does not break the block (no '
        'overflow)', (tester) async {
      final name = 'A genre with a very long name ' * 4;
      await tester.pumpWidget(_page(genres: [name], suggestions: [name]));

      expect(tester.takeException(), isNull);
      expect(tester.getSize(_chip(name).first).width, lessThanOrEqualTo(318));
    });
  });

  test('the suggestions of the design: House, Jazz, Lo-Fi, Synthwave, '
      'Hip-Hop, Techno', () {
    expect(defaultGenreSuggestions, [
      'House',
      'Jazz',
      'Lo-Fi',
      'Synthwave',
      'Hip-Hop',
      'Techno',
    ]);
  });

  group('the labels', () {
    testWidgets('"Music taste" is Inter Medium 12 and "Suggestions" is Inter '
        'Regular 12, both in the soft color', (tester) async {
      await tester.pumpWidget(_page());

      final taste = tester.widget<Text>(find.text('Music taste')).style!;
      expect(taste.fontSize, 12);
      expect(taste.fontWeight, FontWeight.w500);
      expect(taste.color, AppColors.textSoft);
      final suggestions = tester.widget<Text>(find.text('Suggestions')).style!;
      expect(suggestions.fontSize, 12);
      expect(suggestions.fontWeight, FontWeight.w400);
      expect(suggestions.color, AppColors.textSoft);
    });
  });

  group('the chips', () {
    testWidgets('a genre has the chip color, the soft text and an x of 12', (
      tester,
    ) async {
      await tester.pumpWidget(_page());

      final soul = tester.widget<StatusPill>(_chip('Soul'));
      expect(soul.background, AppColors.surfaceChip);
      expect(soul.color, AppColors.textSoft);
      final x = tester.widget<SvgPicture>(
        find.descendant(of: _chip('Soul'), matching: find.byType(SvgPicture)),
      );
      expect(x.bytesLoader.toString(), contains('assets/icons/x.svg'));
      expect(x.width, 12);
      expect(
        x.colorFilter,
        const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
      );
    });

    testWidgets('a suggestion has the same colors and no x', (tester) async {
      await tester.pumpWidget(_page());

      final house = tester.widget<StatusPill>(_chip('House'));
      expect(house.background, AppColors.surfaceChip);
      expect(house.color, AppColors.textSoft);
      expect(
        find.descendant(of: _chip('House'), matching: find.byType(SvgPicture)),
        findsNothing,
      );
    });
  });

  group('without callbacks (the look only)', () {
    testWidgets('a chip is not a button and a tap does nothing', (
      tester,
    ) async {
      await tester.pumpWidget(_page());
      final handle = tester.ensureSemantics();

      expect(find.bySemanticsLabel('Remove Soul'), findsNothing);
      expect(find.bySemanticsLabel('Add House'), findsNothing);
      await tester.tap(_chip('Soul'));
      await tester.tap(_chip('House'));
      await tester.pump();

      expect(_chip('Soul'), findsOneWidget);
      expect(_chip('House'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the dashed button is pale (off)', (tester) async {
      await tester.pumpWidget(_page());

      expect(
        tester.widget<DashedButton>(find.byType(DashedButton)).onPressed,
        isNull,
      );
    });
  });

  group('with callbacks', () {
    testWidgets('a tap on a genre removes that genre', (tester) async {
      final removed = <String>[];
      await tester.pumpWidget(_page(onRemove: removed.add));

      await tester.tap(_chip('Jazz'));
      await tester.pump();

      expect(removed, ['Jazz']);
    });

    testWidgets('a tap on a suggestion adds that genre', (tester) async {
      final added = <String>[];
      await tester.pumpWidget(_page(onAdd: added.add));

      await tester.tap(_chip('Techno'));
      await tester.pump();

      expect(added, ['Techno']);
    });

    testWidgets('a tap on the dashed button asks for a new genre', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_page(onAddNew: () => taps++));

      await tester.tap(find.byType(DashedButton));
      await tester.pump();

      expect(taps, 1);
      expect(
        tester.widget<DashedButton>(find.byType(DashedButton)).onPressed,
        isNotNull,
      );
    });

    testWidgets('a genre taps like a button: Remove Soul, Add House (a screen '
        'reader)', (tester) async {
      await tester.pumpWidget(_page(onRemove: (_) {}, onAdd: (_) {}));
      final handle = tester.ensureSemantics();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove Soul')),
        isSemantics(label: 'Remove Soul', isButton: true, hasTapAction: true),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Add House')),
        isSemantics(label: 'Add House', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('the pointer is a hand on a chip that can be tapped (and only '
        'then)', (tester) async {
      final hand = find.ancestor(
        of: _chip('Soul'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is MouseRegion &&
              widget.cursor == SystemMouseCursors.click,
        ),
      );

      await tester.pumpWidget(_page(onRemove: (_) {}));
      expect(hand, findsOneWidget);

      await tester.pumpWidget(_page());
      expect(hand, findsNothing);
    });

    testWidgets('a chip is one stop for a screen reader: the button, with '
        'nothing inside it (its words are not read a second time)', (
      tester,
    ) async {
      await tester.pumpWidget(_page(onRemove: (_) {}, onAdd: (_) {}));
      final handle = tester.ensureSemantics();

      expect(
        tester.getSemantics(find.bySemanticsLabel('Remove Soul')).childrenCount,
        0,
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Add House')).childrenCount,
        0,
      );
      expect(find.bySemanticsLabel('Soul'), findsNothing);
      expect(find.bySemanticsLabel('House'), findsNothing);
      handle.dispose();
    });

    testWidgets('only the tapped chip reacts', (tester) async {
      final removed = <String>[];
      final added = <String>[];
      await tester.pumpWidget(_page(onRemove: removed.add, onAdd: added.add));

      await tester.tap(_chip('Soul'));
      await tester.tap(_chip('House'));
      await tester.pump();

      expect(removed, ['Soul']);
      expect(added, ['House']);
    });
  });
}

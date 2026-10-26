import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/playlists/library_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The tabs of the Library (mini phase 5.4): Figma `1:2110`, 36 high and as wide as the
// phone (390). The first word starts 20 from the edge, the words are 16 apart, each tab is
// 28 high, and the open one has a round line of 2 at its foot.

const _labels = [
  'Your Playlists',
  'Shared With You',
  'Recently Edited',
  'Public Crates',
];

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 390, child: child),
      ),
    ),
  );
}

Widget _tabs({int selected = 0, ValueChanged<int>? onSelected}) {
  return _page(
    LibraryTabs(
      labels: _labels,
      selectedIndex: selected,
      onSelected: onSelected,
    ),
  );
}

/// The line of 2 under the open tab.
Finder _underline() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).color == AppColors.actionPrimary &&
        (widget.decoration as BoxDecoration).borderRadius ==
            BorderRadius.circular(999),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('LibraryTabs', () {
    testWidgets('is 36 high; the first word starts at x 20', (tester) async {
      await tester.pumpWidget(_tabs());

      expect(
        tester.getRect(find.byType(LibraryTabs)),
        const Rect.fromLTWH(0, 0, 390, 36),
      );
      expect(tester.getRect(find.text('Your Playlists')).left, 20);
    });

    testWidgets('each tab is 28 high in the middle; the words are 16 apart', (
      tester,
    ) async {
      await tester.pumpWidget(_tabs());

      final first = tester.getRect(find.text('Your Playlists'));
      final second = tester.getRect(find.text('Shared With You'));
      final third = tester.getRect(find.text('Recently Edited'));
      expect(first.top, 4);
      expect(first.height, 20);
      expect(second.left - first.right, 16);
      expect(third.left - second.right, 16);
    });

    testWidgets('the open tab is cyan; the others are soft grey', (
      tester,
    ) async {
      await tester.pumpWidget(_tabs(selected: 1));

      expect(styleOf(tester, 'Shared With You').color, AppColors.actionPrimary);
      for (final label in ['Your Playlists', 'Recently Edited']) {
        expect(styleOf(tester, label).color, AppColors.textSoft, reason: label);
      }
      final style = styleOf(tester, 'Shared With You');
      expect(style.fontSize, 14);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(20 / 14, 0.0001));
      expect(style.letterSpacing, 0.14);
    });

    testWidgets('only the open tab has the line: 2 high, round, as wide as '
        'the word, at the foot of the tab', (tester) async {
      await tester.pumpWidget(_tabs(selected: 1));

      expect(_underline(), findsOneWidget);
      final line = tester.getRect(_underline());
      final word = tester.getRect(find.text('Shared With You'));
      expect(line.height, 2);
      expect(line.left, word.left);
      expect(line.width, word.width);
      // The tab is 28 high from y 4: the word (20), 8 of space, and the line at the foot
      // of the 28 (so 2 under the 8 of space... the line sits in the last 2 of it).
      expect(line.bottom, 32);
    });

    testWidgets('the line follows the open tab', (tester) async {
      await tester.pumpWidget(_tabs(selected: 0));
      final first = tester.getRect(_underline());
      await tester.pumpWidget(_tabs(selected: 2));
      final third = tester.getRect(_underline());

      expect(first.left, 20);
      expect(third.left, tester.getRect(find.text('Recently Edited')).left);
    });

    testWidgets('a tap gives the number of the tab', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(_tabs(onSelected: taps.add));

      await tester.tap(find.text('Shared With You'));
      await tester.tap(find.text('Your Playlists'));

      expect(taps, [1, 0]);
    });

    testWidgets('a tap under the word, in the 8 of space of the tab, counts', (
      tester,
    ) async {
      final taps = <int>[];
      await tester.pumpWidget(_tabs(onSelected: taps.add));

      final word = tester.getRect(find.text('Shared With You'));
      await tester.tapAt(Offset(word.center.dx, word.bottom + 4));

      expect(taps, [1]);
    });

    testWidgets('with no onSelected a tap does nothing', (tester) async {
      await tester.pumpWidget(_tabs());

      await tester.tap(find.text('Shared With You'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('the row scrolls sideways: the last tab comes in view', (
      tester,
    ) async {
      await tester.pumpWidget(_tabs());
      // The last word is cut by the edge of the phone.
      expect(
        tester.getRect(find.text('Public Crates')).right,
        greaterThan(390),
      );

      await tester.drag(find.byType(LibraryTabs), const Offset(-300, 0));
      await tester.pumpAndSettle();

      final last = tester.getRect(find.text('Public Crates'));
      expect(last.right, lessThanOrEqualTo(390));
      // It ends 20 from the edge, like the first one started.
      expect(last.right, 370);
    });

    testWidgets('a screen reader hears each tab as a button, and which is '
        'selected', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_tabs(selected: 1, onSelected: (_) {}));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Shared With You')),
        isSemantics(
          label: 'Shared With You',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
          hasSelectedState: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('Your Playlists')),
        isSemantics(
          label: 'Your Playlists',
          isButton: true,
          hasTapAction: true,
          hasSelectedState: true,
        ),
      );
      handle.dispose();
    });
  });
}

import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/profile/crate_collection.dart';
import 'package:app/features/profile/genre_editor.dart';
import 'package:app/features/profile/profile_frame.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The parts of the Profile pages for a wide window (bonus VI.1): the row of crates that
// holds as many crates as fit, Edit Profile kept as wide as on a phone, and the
// keyboard of a computer on the crates and on the genres of Edit profile.

/// Draws [child] [width] wide at the top left of a window of 1400 x 900.
Future<void> _show(
  WidgetTester tester,
  Widget child, {
  required double width,
}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    ),
  );
}

List<Widget> _crates(int count, {ValueChanged<int>? onTap}) => [
  for (var i = 0; i < count; i++)
    CrateCard(
      key: ValueKey(i),
      title: 'Crate $i',
      subtitle: 'A line',
      tracksCount: 3,
      onTap: onTap == null ? null : () => onTap(i),
    ),
];

void main() {
  setUpAll(loadAppFonts);

  group('the row of crates of a wide page', () {
    for (final (width, count) in [(760.0, 4), (616.0, 3), (492.0, 2)]) {
      testWidgets('$width wide: the first $count crates, 8 apart', (
        tester,
      ) async {
        await _show(tester, CrateGrid(cards: _crates(6)), width: width);

        expect(find.byType(CrateCard), findsNWidgets(count));
        final crate = (width - (count - 1) * CrateGrid.gap) / count;
        expect(crate, greaterThanOrEqualTo(CrateGrid.minCrateWidth));
        for (var i = 0; i < count; i++) {
          final rect = tester.getRect(find.byKey(ValueKey(i)));
          expect(rect.left, closeTo(i * (crate + CrateGrid.gap), 0.01));
          expect(rect.width, closeTo(crate, 0.01));
          expect(rect.top, 0);
        }
      });
    }

    testWidgets('never more than 4 crates side by side', (tester) async {
      await _show(tester, CrateGrid(cards: _crates(6)), width: 1200);

      expect(find.byType(CrateCard), findsNWidgets(CrateGrid.maxCrates));
    });

    testWidgets('one crate keeps the width of its column', (tester) async {
      await _show(tester, CrateGrid(cards: _crates(1)), width: 616);

      expect(
        tester.getSize(find.byType(CrateCard)).width,
        closeTo((616 - 2 * CrateGrid.gap) / 3, 0.01),
      );
    });

    testWidgets('a crate is a button for the keyboard of a computer too', (
      tester,
    ) async {
      final taps = <int>[];
      await _show(
        tester,
        CrateGrid(cards: _crates(4, onTap: taps.add)),
        width: 760,
      );

      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      await tester.tap(find.text('Crate 3'));

      expect(taps, [1, 3]);
    });
  });

  testWidgets('a genre of Edit profile is a button for the keyboard of a '
      'computer too', (tester) async {
    final removed = <String>[];
    final added = <String>[];
    await _show(
      tester,
      GenreEditor(
        genres: const ['Soul', 'Jazz'],
        suggestions: const ['House'],
        onRemove: removed.add,
        onAdd: added.add,
        onAddNew: () {},
      ),
      width: 528,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    // Jazz, + Add genre, then the suggestion House.
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();

    expect(removed, ['Soul']);
    expect(added, ['House']);
  });

  group('Edit Profile on a wide card', () {
    testWidgets('with buttonMaxWidth: as wide as on a phone, in the middle', (
      tester,
    ) async {
      await _show(
        tester,
        const ProfilePersonaCard(
          name: 'Maya Lin',
          buttonMaxWidth: ProfileFrame.buttonMaxWidth,
        ),
        width: 616,
      );

      final button = tester.getRect(find.byType(SecondaryButton));
      expect(button.width, ProfileFrame.buttonMaxWidth);
      expect(button.center.dx, 616 / 2);
    });

    testWidgets('without it (a phone): the whole width of the card', (
      tester,
    ) async {
      await _show(
        tester,
        const ProfilePersonaCard(name: 'Maya Lin'),
        width: 616,
      );

      expect(tester.getSize(find.byType(SecondaryButton)).width, 616 - 32);
    });

    testWidgets('a card narrower than the cap: the button fills it', (
      tester,
    ) async {
      await _show(
        tester,
        const ProfilePersonaCard(
          name: 'Maya Lin',
          buttonMaxWidth: ProfileFrame.buttonMaxWidth,
        ),
        width: ProfileFrame.personaWidth,
      );

      expect(
        tester.getSize(find.byType(SecondaryButton)).width,
        ProfileFrame.personaWidth - 32,
      );
    });
  });
}

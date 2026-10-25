import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/event_cover_placeholder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';

// What an event shows in place of a photo (mini phase 4.6): a dark tile with a muted
// music note in the middle. The backend has no picture for an event.

void main() {
  testWidgets('fills the place it is given, in the color of a raised surface', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 120,
            height: 80,
            child: EventCoverPlaceholder(noteHeight: 30),
          ),
        ),
      ),
    );

    expect(
      tester.getRect(find.byType(EventCoverPlaceholder)),
      const Rect.fromLTWH(0, 0, 120, 80),
    );
    expect(
      tester
          .widget<ColoredBox>(
            find.descendant(
              of: find.byType(EventCoverPlaceholder),
              matching: find.byType(ColoredBox),
            ),
          )
          .color,
      AppColors.surfaceRaised,
    );
  });

  testWidgets('the note is in the middle, muted, with the ratio of its file '
      '(2 to 3)', (tester) async {
    await tester.pumpWidget(
      cardPage(
        const Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 120,
            height: 80,
            child: EventCoverPlaceholder(noteHeight: 30),
          ),
        ),
      ),
    );

    final note = iconNamed('music_note_13.svg');
    expectSize(tester, note, 20, 30);
    expect(tester.getCenter(note), const Offset(60, 40));
    expect(
      iconColor(tester, 'music_note_13.svg'),
      const ColorFilter.mode(AppColors.textMuted, BlendMode.srcIn),
    );
  });
}

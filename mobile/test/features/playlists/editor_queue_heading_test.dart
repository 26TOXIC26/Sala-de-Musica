import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/playlists/editor_queue_heading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The line over the songs (mini phase 5.8): Figma `1:84`, 350 x 20: *QUEUE ORDER* and
// *Press & drag handles to reorder*, a line of 16 each and 4 under them.

Widget _heading({String? hint}) {
  return cardPage(
    Align(
      alignment: Alignment.topLeft,
      child: hint == null
          ? const EditorQueueHeading()
          : EditorQueueHeading(hint: hint),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('EditorQueueHeading', () {
    testWidgets('is 350 x 20; the two texts are 16 high at the top', (
      tester,
    ) async {
      await tester.pumpWidget(_heading());

      expect(
        tester.getRect(find.byType(EditorQueueHeading)),
        const Rect.fromLTWH(0, 0, 350, 20),
      );
      expect(tester.getRect(find.text('QUEUE ORDER')).topLeft, Offset.zero);
      expect(tester.getRect(find.text('QUEUE ORDER')).height, 16);
      final hint = tester.getRect(find.text('Press & drag handles to reorder'));
      expect(hint.right, 350);
      expect(hint.top, 0);
      expect(hint.height, 16);
    });

    testWidgets(
      'the styles: Inter Medium 12 in the soft color; tracking 0.6 and '
      '0.24',
      (tester) async {
        await tester.pumpWidget(_heading());

        final title = styleOf(tester, 'QUEUE ORDER');
        expect(title.color, AppColors.textSoft);
        expect(title.fontSize, 12);
        expect(title.fontWeight, FontWeight.w500);
        expect(title.height, closeTo(16 / 12, 0.0001));
        expect(title.letterSpacing, 0.6);
        final hint = styleOf(tester, 'Press & drag handles to reorder');
        expect(hint.color, AppColors.textSoft);
        expect(hint.height, closeTo(16 / 12, 0.0001));
        expect(hint.letterSpacing, 0.24);
      },
    );

    testWidgets('an empty hint draws nothing on the right', (tester) async {
      await tester.pumpWidget(_heading(hint: ''));

      expect(find.text('Press & drag handles to reorder'), findsNothing);
      expect(find.text('QUEUE ORDER'), findsOneWidget);
      expect(tester.getSize(find.byType(EditorQueueHeading)).height, 20);
    });

    testWidgets('a long hint is cut and keeps 12 from the title', (
      tester,
    ) async {
      await tester.pumpWidget(_heading(hint: 'Hint ' * 40));

      expect(tester.takeException(), isNull);
      final hint = find.text('Hint ' * 40);
      expect(tester.widget<Text>(hint).overflow, TextOverflow.ellipsis);
      expect(tester.getSize(hint).height, 16);
      expect(
        tester.getRect(hint).left -
            tester.getRect(find.text('QUEUE ORDER')).right,
        12,
      );
    });
  });
}

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/events/live_room_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The small message under the top bar of the live room (mini phase 4.15). The numbers
// come from the Figma frame `1:1355`, the toast pill `1:1359`: the card color, a light
// shadow, 12 and 6 inside, a dot of 8, 4, then the words in Inter SemiBold 12.

const _message =
    'You are outside the event perimeter (120m away, max allowed 50m).';

Widget _toast({
  String message = 'Nope.',
  VoidCallback? onTap,
  bool isError = true,
}) {
  return Align(
    alignment: Alignment.topLeft,
    child: LiveRoomToast(message: message, onTap: onTap, isError: isError),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'a short message is a pill: 12 and 6 inside, a dot of 8 and 4 before the '
    'words',
    (tester) async {
      await tester.pumpWidget(cardPage(_toast()));

      final words = tester.getRect(find.text('Nope.'));
      final pill = tester.getRect(find.byType(LiveRoomToast));
      expect(words.left - pill.left, 12 + 8 + 4);
      expect(pill.right - words.right, 12);
      expect(words.top - pill.top, 6);
      expect(words.height, 16);
      expect(pill.height, 28);
    },
  );

  testWidgets(
    'the pill has the card color, round corners and the light shadow',
    (tester) async {
      await tester.pumpWidget(cardPage(_toast()));

      final decoration = decorationAround(tester, find.text('Nope.'));
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(18));
      expect(decoration.boxShadow, AppShadows.subtle);
    },
  );

  testWidgets('the dot is 8 wide and in the error color', (tester) async {
    await tester.pumpWidget(cardPage(_toast()));

    final dot = find.byWidgetPredicate(
      (widget) =>
          widget is DecoratedBox &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).shape == BoxShape.circle,
    );
    expect(tester.getSize(dot), const Size(8, 8));
    expect(
      (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
      AppColors.textError,
    );
  });

  testWidgets('the words are Inter SemiBold 12, a line of 16, tracking 0.24', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_toast()));

    final style = styleOf(tester, 'Nope.');
    expect(style.fontWeight, FontWeight.w600);
    expect(style.fontSize, 12);
    expect(style.height, closeTo(16 / 12, 0.001));
    expect(style.letterSpacing, 0.24);
    expect(style.color, AppColors.textPrimary);
  });

  testWidgets(
    'a long message takes up to three lines and stays inside the width',
    (tester) async {
      await tester.pumpWidget(cardPage(_toast(message: _message)));

      final pill = tester.getRect(find.byType(LiveRoomToast));
      expect(pill.width, lessThanOrEqualTo(350));
      final text = tester.widget<Text>(find.text(_message));
      expect(text.maxLines, 3);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('a tap calls onTap; with none nothing happens', (tester) async {
    var taps = 0;
    await tester.pumpWidget(cardPage(_toast(onTap: () => taps++)));
    await tester.tap(find.text('Nope.'));
    expect(taps, 1);

    await tester.pumpWidget(cardPage(_toast()));
    await tester.tap(find.text('Nope.'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader hears the message, and it is a live region', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_toast(message: _message)));

    final node = tester.getSemantics(find.bySemanticsLabel(_message));
    expect(node.flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });

  testWidgets(
    'a tap on the empty part of the pill closes it too (the whole pill is '
    'the button)',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(_toast(onTap: () => taps++)));

      final pill = tester.getRect(find.byType(LiveRoomToast));
      await tester.tapAt(pill.topLeft + const Offset(3, 3));

      expect(taps, 1);
    },
  );

  testWidgets('good news (isError false) has a cyan dot, a problem a red one', (
    tester,
  ) async {
    Color dotColor() {
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      return (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration)
          .color!;
    }

    await tester.pumpWidget(cardPage(_toast(isError: false)));
    expect(dotColor(), AppColors.accentCyan);

    await tester.pumpWidget(cardPage(_toast()));
    expect(dotColor(), AppColors.textError);
  });

  testWidgets('a toast made with no isError is a problem: its dot is red', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        const Align(
          alignment: Alignment.topLeft,
          child: LiveRoomToast(message: 'Nope.'),
        ),
      ),
    );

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
}

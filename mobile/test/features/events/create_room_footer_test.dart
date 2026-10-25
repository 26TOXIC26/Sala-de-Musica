import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/create_room_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The bottom of the Create Room page (mini phase 4.10). The numbers come from the Figma
// frame "Music Room — Create Room" (`1:1098`), block `1:1325`: a line of 40, 12, a button
// of 48.

Widget _footer({
  String summary = 'Public Room · 50 m geofence',
  bool ready = true,
  VoidCallback? onPressed,
  String label = 'Review Room',
}) {
  return CreateRoomFooter(
    summary: summary,
    isReady: ready,
    onPressed: onPressed ?? () {},
    buttonLabel: label,
  );
}

Finder _dot() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 x 100: the line of 40, 12, the button of 48', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_footer()));

    expect(
      tester.getRect(find.byType(CreateRoomFooter)),
      const Rect.fromLTWH(0, 0, 350, 100),
    );
  });

  group('the line', () {
    testWidgets('is 40 high: the text-field color, corners of 12, 12 inside', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_footer()));

      final line = find
          .ancestor(
            of: find.text('Public Room · 50 m geofence'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      expect(tester.getRect(line), const Rect.fromLTWH(0, 0, 350, 40));
      final decoration =
          tester.widget<DecoratedBox>(line).decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets(
      'the icon is a cyan broadcast of 15 x 10.6 at x 12; the text is '
      '8 after it',
      (tester) async {
        await tester.pumpWidget(cardPage(_footer()));

        final icon = iconNamed('broadcast_15.svg');
        expect(tester.getRect(icon).left, 12);
        expectSize(tester, icon, 15, 10.6125);
        expect(tester.getCenter(icon).dy, 20);
        expect(
          iconColor(tester, 'broadcast_15.svg'),
          const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
        );
        final text = tester.getRect(find.text('Public Room · 50 m geofence'));
        expect(text.left, closeTo(12 + 15 + 8, 0.001));
        expect(text.top, 12);
        expect(text.height, 16);
      },
    );

    testWidgets('the text is Inter Medium 12, a line of 16, tracking 0.24', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_footer()));

      final style = tester
          .widget<Text>(find.text('Public Room · 50 m geofence'))
          .style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets('a long sentence is cut with three dots and the dot stays', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(_footer(summary: 'A very long summary ' * 10)),
      );

      final text = tester.widget<Text>(
        find.textContaining('A very long summary'),
      );
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(_dot()).right, 350 - 12);
      // The words stop 8 before the dot.
      expect(
        tester.getRect(_dot()).left -
            tester.getRect(find.textContaining('A very long summary')).right,
        8,
      );
    });

    testWidgets(
      'the dot is 8, 12 from the right edge, in the middle: green when '
      'the form is ready',
      (tester) async {
        await tester.pumpWidget(cardPage(_footer()));

        expect(tester.getRect(_dot()), const Rect.fromLTWH(330, 16, 8, 8));
        final decoration =
            tester.widget<DecoratedBox>(_dot()).decoration as BoxDecoration;
        expect(decoration.color, AppColors.statusSuccess);
      },
    );

    testWidgets('the dot is muted when the form is not ready', (tester) async {
      await tester.pumpWidget(cardPage(_footer(ready: false)));

      final decoration =
          tester.widget<DecoratedBox>(_dot()).decoration as BoxDecoration;
      expect(decoration.color, AppColors.textMuted);
    });
  });

  group('the button', () {
    testWidgets(
      'is 350 x 48, 12 under the line: cyan, corners of 12, the glow',
      (tester) async {
        await tester.pumpWidget(cardPage(_footer()));

        final button = find.ancestor(
          of: find.text('Review Room'),
          matching: find.byType(InkWell),
        );
        expect(tester.getRect(button), const Rect.fromLTWH(0, 52, 350, 48));
        final material = tester.widget<Material>(
          find.ancestor(of: button, matching: find.byType(Material)).first,
        );
        expect(material.color, AppColors.actionPrimary);
        expect(material.borderRadius, BorderRadius.circular(12));
        final box = tester.widget<DecoratedBox>(
          find.ancestor(of: button, matching: find.byType(DecoratedBox)).first,
        );
        expect(
          (box.decoration as BoxDecoration).boxShadow,
          AppShadows.createButtonGlow,
        );
        expect(
          tester.widget<InkWell>(button).borderRadius,
          BorderRadius.circular(12),
        );
      },
    );

    testWidgets(
      'the text is Inter SemiBold 16, a line of 22, in the page color; '
      'the arrow of 12 is 8 after it, and both are in the middle',
      (tester) async {
        await tester.pumpWidget(cardPage(_footer()));

        final style = tester.widget<Text>(find.text('Review Room')).style!;
        expect(style.fontFamily, AppText.bodyFont);
        expect(style.fontWeight, FontWeight.w600);
        expect(style.fontSize, 16);
        expect(style.height, closeTo(22 / 16, 0.001));
        expect(style.color, AppColors.textOnPrimary);
        final text = tester.getRect(find.text('Review Room'));
        expect(text.height, 22);
        final arrow = iconNamed('arrow_right_12.svg');
        expectSize(tester, arrow, 12, 12);
        expect(tester.getRect(arrow).left - text.right, closeTo(8, 0.01));
        expect(
          iconColor(tester, 'arrow_right_12.svg'),
          const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
        );
        final both = text.expandToInclude(tester.getRect(arrow));
        expect(both.center.dx, closeTo(175, 0.01));
        expect(both.center.dy, 52 + 24);
      },
    );

    testWidgets('a tap calls onPressed', (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(_footer(onPressed: () => taps++)));

      await tester.tap(find.text('Review Room'));
      await tester.tap(iconNamed('arrow_right_12.svg'));

      expect(taps, 2);
    });

    testWidgets('the text can be changed', (tester) async {
      await tester.pumpWidget(cardPage(_footer(label: 'Go on')));

      expect(find.text('Go on'), findsOneWidget);
      expect(find.text('Review Room'), findsNothing);
    });

    testWidgets('by default the button says Review Room', (tester) async {
      await tester.pumpWidget(
        cardPage(
          CreateRoomFooter(summary: 'x', isReady: true, onPressed: () {}),
        ),
      );

      expect(find.text('Review Room'), findsOneWidget);
      expect(find.text('Create Room & Open Queue'), findsNothing);
    });

    testWidgets('a screen reader hears one button with its text', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_footer()));

      final node = tester.getSemantics(find.bySemanticsLabel('Review Room'));
      expect(node.flagsCollection.isButton, isTrue);
      expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);
      handle.dispose();
    });

    testWidgets('a long text stays on one line', (tester) async {
      await tester.pumpWidget(
        cardPage(_footer(label: 'A very long text ' * 8)),
      );

      final text = tester.widget<Text>(find.textContaining('A very long text'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });
  });
}

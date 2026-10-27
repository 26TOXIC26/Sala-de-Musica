import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/playlists/editor_conflict_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The card *Order Conflict Resolved* (mini phase 5.12): Figma `1:188`, 350 wide, 16 inside, the
// icon of 32, the title with the time at the right end, the text, and the button.

Widget _card({
  String time = 'Just now',
  VoidCallback? onAcknowledge,
  double width = 350,
}) {
  return MaterialApp(
    theme: ThemeData.dark(),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: EditorConflictCard(
            timeText: time,
            onAcknowledge: onAcknowledge,
          ),
        ),
      ),
    ),
  );
}

Finder get _button =>
    find.ancestor(of: find.text('Acknowledge'), matching: find.byType(InkWell));

void main() {
  setUpAll(loadAppFonts);

  group('the size and the parts', () {
    testWidgets('is as wide as the space it has, and 134 high with a text of 2 '
        'lines', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(EditorConflictCard)),
        const Rect.fromLTWH(0, 0, 350, 134),
      );
      // The text takes 2 lines of 18 at the width of 278.
      expect(
        tester.getSize(find.text(EditorConflictCard.message)),
        const Size(278, 36),
      );
    });

    testWidgets('the card color, corners of 12 and the shadow of the floating '
        'buttons', (tester) async {
      await tester.pumpWidget(_card());

      final decoration = decorationAround(
        tester,
        find.text(EditorConflictCard.title),
      );
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, AppShadows.floating);
    });

    testWidgets('the round icon: 32, 16 from the left, 18 from the top', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final circle = find.ancestor(
        of: iconNamed('merge_arrows_13.svg'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(tester.getRect(circle), const Rect.fromLTWH(16, 18, 32, 32));
      expect(
        ((tester.widget<Container>(circle)).decoration as BoxDecoration).color,
        AppColors.surfaceError,
      );
    });

    testWidgets('the arrows are 9 x 12.75, in the middle of the circle, in the '
        'error color', (tester) async {
      await tester.pumpWidget(_card());

      expectSize(tester, iconNamed('merge_arrows_13.svg'), 9, 12.75);
      expect(
        tester.getCenter(iconNamed('merge_arrows_13.svg')),
        const Offset(32, 34),
      );
      expect(
        iconColor(tester, 'merge_arrows_13.svg'),
        const ColorFilter.mode(AppColors.textError, BlendMode.srcIn),
      );
    });

    testWidgets('the title: 8 after the icon, a line of 24, at the top of the '
        'padding', (tester) async {
      await tester.pumpWidget(_card());

      final title = tester.getRect(find.text(EditorConflictCard.title));
      expect(title.left, 56);
      expect(title.top, 16);
      expect(title.height, 24);
    });

    testWidgets(
      'the time is at the right end, in the middle of the title line',
      (tester) async {
        await tester.pumpWidget(_card(time: '10m ago'));

        final time = tester.getRect(find.text('10m ago'));
        expect(time.right, 334);
        expect(time.height, 16);
        expect(time.center.dy, 28);
      },
    );

    testWidgets('the text is 2 under the title, at the same left', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final text = tester.getRect(find.text(EditorConflictCard.message));
      expect(text.left, 56);
      expect(text.top, 42);
    });

    testWidgets('the button: 28 high, at the right, 4 + 8 under the text', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final button = tester.getRect(_button);
      expect(button.height, 28);
      expect(button.right, 334);
      // 16 + the text column (24 + 2 + 36) + 8 + 4.
      expect(button.top, 90);
      expect(button.width, tester.getSize(find.text('Acknowledge')).width + 16);
    });

    testWidgets('the card ends 16 under the button', (tester) async {
      await tester.pumpWidget(_card());

      expect(
        tester.getRect(find.byType(EditorConflictCard)).bottom,
        tester.getRect(_button).bottom + 16,
      );
    });
  });

  group('the look of the words', () {
    testWidgets('the title: Plus Jakarta Sans SemiBold 18, a line of 24, '
        'tracking -0.09', (tester) async {
      await tester.pumpWidget(_card());

      final style = styleOf(tester, EditorConflictCard.title);
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w600);
      expect(style.height, closeTo(24 / 18, 0.001));
      expect(style.letterSpacing, -0.09);
      expect(style.color, AppColors.textPrimary);
    });

    testWidgets(
      'the time: Inter Medium 12, a line of 16, tracking 0.24, soft',
      (tester) async {
        await tester.pumpWidget(_card());

        final style = styleOf(tester, 'Just now');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textSoft);
      },
    );

    testWidgets('the text: Inter 12, a line of 18, tracking 0.12, soft', (
      tester,
    ) async {
      await tester.pumpWidget(_card());

      final style = styleOf(tester, EditorConflictCard.message);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w400);
      expect(style.height, closeTo(18 / 12, 0.001));
      expect(style.letterSpacing, 0.12);
      expect(style.color, AppColors.textSoft);
    });

    testWidgets(
      'the button: cyan, corners of 8, dark words (Inter Medium 12, a '
      'line of 16, tracking 0.24)',
      (tester) async {
        await tester.pumpWidget(_card());

        final material = tester.widget<Material>(
          find.ancestor(of: _button, matching: find.byType(Material)).first,
        );
        expect(material.color, AppColors.actionPrimary);
        expect(material.borderRadius, BorderRadius.circular(8));
        final style = styleOf(tester, 'Acknowledge');
        expect(style.fontSize, 12);
        expect(style.fontWeight, FontWeight.w500);
        expect(style.height, closeTo(16 / 12, 0.001));
        expect(style.letterSpacing, 0.24);
        expect(style.color, AppColors.textOnPrimary);
      },
    );

    testWidgets('the words of the card', (tester) async {
      await tester.pumpWidget(_card());

      expect(find.text('Order Conflict Resolved'), findsOneWidget);
      expect(
        find.text(
          'Someone changed the order at the same time. We loaded the latest '
          'order.',
        ),
        findsOneWidget,
      );
      expect(find.text('Acknowledge'), findsOneWidget);
      // The backend has no history, so there is no second button.
      expect(find.text('View History'), findsNothing);
    });
  });

  group('the button', () {
    testWidgets('calls onAcknowledge once; with none a tap does nothing', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(_card(onAcknowledge: () => taps++));

      await tester.tap(find.text('Acknowledge'));
      expect(taps, 1);

      await tester.pumpWidget(_card());
      await tester.tap(find.text('Acknowledge'));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a screen reader hears a button with its name and a tap', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(onAcknowledge: () {}));

      expect(
        tester.getSemantics(find.bySemanticsLabel('Acknowledge')),
        isSemantics(label: 'Acknowledge', isButton: true, hasTapAction: true),
      );
      handle.dispose();
    });

    testWidgets('a screen reader reads the title, the time and the text', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(_card(time: '2m ago', onAcknowledge: () {}));

      expect(find.bySemanticsLabel('Order Conflict Resolved'), findsOneWidget);
      expect(find.bySemanticsLabel('2m ago'), findsOneWidget);
      expect(find.bySemanticsLabel(EditorConflictCard.message), findsOneWidget);
      handle.dispose();
    });
  });

  group('a narrow card', () {
    testWidgets('of 280 does not overflow: the title is cut with …', (
      tester,
    ) async {
      await tester.pumpWidget(_card(width: 280, time: '10m ago'));

      expect(tester.takeException(), isNull);
      final title = tester.widget<Text>(find.text(EditorConflictCard.title));
      expect(title.maxLines, 1);
      expect(title.overflow, TextOverflow.ellipsis);
      // The time keeps its place at the right end.
      expect(tester.getRect(find.text('10m ago')).right, 264);
    });

    testWidgets('the title is cut 8 before the time', (tester) async {
      await tester.pumpWidget(_card(width: 280, time: '10m ago'));

      final title = tester.getRect(find.text(EditorConflictCard.title));
      final time = tester.getRect(find.text('10m ago'));
      expect(time.left - title.right, 8);
    });

    testWidgets('a long time does not push the card out', (tester) async {
      await tester.pumpWidget(_card(time: '23h ago'));

      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('23h ago')).right, 334);
    });
  });
}

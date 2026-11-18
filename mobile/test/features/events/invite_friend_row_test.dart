import 'dart:ui' show SemanticsAction;

import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/premium_ring.dart';

// A friend in the sheet *Invite friends* (mini phase 4.18). The numbers come from the Figma
// frame `17:49787`, the List row of `17:53344`: 350 x 72, the text field color, corners of 12, 14
// inside, a picture of 44, 12, the name, 12, and a check circle of 24.

Widget _row({
  String name = 'Julian K.',
  bool selected = false,
  VoidCallback? onTap,
  ImageProvider? image,
}) {
  return InviteFriendRow(
    name: name,
    selected: selected,
    onTap: onTap,
    image: image,
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets(
    'the row is 350 x 72: the text field color, corners of 12, no shadow',
    (tester) async {
      await tester.pumpWidget(cardPage(_row()));

      expectSize(tester, find.byType(InviteFriendRow), 350, 72);
      final decoration = decorationAround(tester, find.text('Julian K.'));
      expect(decoration.color, AppColors.surfaceTextField);
      expect(decoration.borderRadius, BorderRadius.circular(12));
      expect(decoration.boxShadow, isNull);
    },
  );

  testWidgets('the picture is 44 at (14, 14), the name starts 12 after it', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_row()));

    expect(
      tester.getRect(find.byType(AppAvatar)),
      const Rect.fromLTWH(14, 14, 44, 44),
    );
    final name = tester.getRect(find.text('Julian K.'));
    expect(name.left, 14 + 44 + 12);
    expect(name.height, 22);
    expect(tester.getCenter(find.text('Julian K.')).dy, 36);
  });

  testWidgets('the name is Inter Semi Bold 14 with a line of 22', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_row()));

    final style = styleOf(tester, 'Julian K.');
    expect(style.fontSize, 14);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.height, closeTo(22 / 14, 0.001));
  });

  testWidgets(
    'the check circle is 24, at the right edge 14 inside, in the middle',
    (tester) async {
      await tester.pumpWidget(cardPage(_row()));

      final circle = tester.getRect(_circle());
      expect(circle, const Rect.fromLTWH(350 - 14 - 24, 24, 24, 24));
    },
  );

  testWidgets(
    'a friend who is not chosen has a ring of 1.5 in the soft color and no check',
    (tester) async {
      await tester.pumpWidget(cardPage(_row()));

      final decoration =
          tester.widget<DecoratedBox>(_circle()).decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, AppColors.surfaceTransparent);
      expect(
        decoration.border,
        Border.all(color: AppColors.textSoft, width: 1.5),
      );
      expect(iconNamed('check_14.svg'), findsNothing);
    },
  );

  testWidgets(
    'a friend who is chosen has a cyan disc with a check of 14 in the page color',
    (tester) async {
      await tester.pumpWidget(cardPage(_row(selected: true)));

      final decoration =
          tester.widget<DecoratedBox>(_circle()).decoration as BoxDecoration;
      expect(decoration.color, AppColors.actionPrimary);
      expect(
        decoration.border,
        Border.all(color: AppColors.actionPrimary, width: 1.5),
      );
      final check = iconNamed('check_14.svg');
      expectSize(tester, check, 14, 14);
      expect(
        iconColor(tester, 'check_14.svg'),
        const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
      );
      expect(tester.getCenter(check), tester.getCenter(_circle()));
    },
  );

  testWidgets('a long name stays on one line and ends with ...', (
    tester,
  ) async {
    await tester.pumpWidget(
      cardPage(
        _row(
          name: 'A very very long name that does not fit in this row at all',
        ),
      ),
    );

    final text = tester.widget<Text>(find.textContaining('A very very long'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
    expectSize(tester, find.byType(InviteFriendRow), 350, 72);
  });

  testWidgets('a tap calls onTap, and a row with no onTap does nothing', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(cardPage(_row(onTap: () => taps++)));
    await tester.tap(find.text('Julian K.'));
    await tester.tap(find.byType(AppAvatar));
    expect(taps, 2);

    await tester.pumpWidget(cardPage(_row()));
    await tester.tap(find.text('Julian K.'));
    expect(taps, 2);
  });

  testWidgets(
    'with no picture the person icon shows; with one the picture is used',
    (tester) async {
      await tester.pumpWidget(cardPage(_row()));
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, isNull);

      const image = NetworkImage('https://example.com/julian.png');
      await tester.pumpWidget(cardPage(_row(image: image)));
      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, image);
    },
  );

  testWidgets(
    'a screen reader reads the name, and whether the friend is chosen',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_row(onTap: () {})));

      var node = tester.getSemantics(find.bySemanticsLabel('Julian K.'));
      expect(node.label, 'Julian K.');
      expect(node.flagsCollection.isChecked.name, 'isFalse');
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

      await tester.pumpWidget(cardPage(_row(selected: true, onTap: () {})));
      node = tester.getSemantics(find.bySemanticsLabel('Julian K.'));
      expect(node.flagsCollection.isChecked.name, 'isTrue');
      handle.dispose();
    },
  );

  testWidgets('a long name stops 12 before the check circle', (tester) async {
    await tester.pumpWidget(
      cardPage(
        _row(
          name: 'A very very long name that does not fit in this row at all',
        ),
      ),
    );

    final words = tester.getRect(find.textContaining('A very very long'));
    expect(words.right, tester.getRect(_circle()).left - 12);
  });
}

/// The round box on the right of the row.
Finder _circle() {
  return find.byWidgetPredicate(
    (widget) =>
        widget is DecoratedBox &&
        widget.decoration is BoxDecoration &&
        (widget.decoration as BoxDecoration).shape == BoxShape.circle,
  );

  testWidgets(
    'a Premium friend has the ring of the primary color on the picture (bonus VI.3)',
    (tester) async {
      await tester.pumpWidget(
        cardPage(
          const InviteFriendRow(
            name: 'Julian K.',
            selected: false,
            premium: true,
          ),
        ),
      );

      expect(find.byType(PremiumRing), findsOneWidget);
      expectSize(tester, find.byType(InviteFriendRow), 350, 72);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
    },
  );

  testWidgets('a Free friend has no ring', (tester) async {
    await tester.pumpWidget(cardPage(_row()));

    expect(find.byType(PremiumRing), findsNothing);
  });
}

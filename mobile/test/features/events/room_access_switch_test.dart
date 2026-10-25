import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/room_access_switch.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The switch *Public (Nearby)* / *Private (Invite)* (mini phase 4.9). The numbers come
// from the Figma frame "Music Room — Create Room" (`1:1098`), box `1:1238`: the page
// color, corners of 12, 4 inside, buttons of 40 with corners of 8.

Widget _switch({bool isPublic = true, ValueChanged<bool>? onChanged}) {
  return RoomAccessSwitch(isPublic: isPublic, onChanged: onChanged ?? (_) {});
}

Finder _button(String label) {
  return find.ancestor(of: find.text(label), matching: find.byType(InkWell));
}

Finder _decoratedAround(String label) {
  return find.ancestor(
    of: find.text(label),
    matching: find.byType(DecoratedBox),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('is 350 x 48: the page color, corners of 12', (tester) async {
    await tester.pumpWidget(cardPage(_switch()));

    expect(
      tester.getRect(find.byType(RoomAccessSwitch)),
      const Rect.fromLTWH(0, 0, 350, 48),
    );
    final box = tester.widget<DecoratedBox>(
      find
          .descendant(
            of: find.byType(RoomAccessSwitch),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.color, AppColors.backgroundPage);
    expect(decoration.borderRadius, BorderRadius.circular(12));
  });

  testWidgets('two buttons of 40, 4 inside and 4 apart: each one is half', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_switch()));

    expect(
      tester.getRect(_button('Public (Nearby)')),
      const Rect.fromLTWH(4, 4, 169, 40),
    );
    expect(
      tester.getRect(_button('Private (Invite)')),
      const Rect.fromLTWH(177, 4, 169, 40),
    );
  });

  testWidgets(
    'the button that is on has the chip color, a light shadow, corners '
    'of 8, a cyan icon and white text',
    (tester) async {
      await tester.pumpWidget(cardPage(_switch()));

      final material = tester.widget<Material>(
        find
            .ancestor(
              of: find.text('Public (Nearby)'),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(material.color, AppColors.surfaceChip);
      expect(material.borderRadius, BorderRadius.circular(8));
      final shadow = tester.widget<DecoratedBox>(
        _decoratedAround('Public (Nearby)').first,
      );
      expect((shadow.decoration as BoxDecoration).boxShadow, AppShadows.subtle);
      expect(
        tester.widget<Text>(find.text('Public (Nearby)')).style!.color,
        AppColors.textPrimary,
      );
      expect(
        iconColor(tester, 'globe_13.svg'),
        const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
      );
    },
  );

  testWidgets('the button that is off has no color, no shadow, soft text and a '
      'soft icon', (tester) async {
    await tester.pumpWidget(cardPage(_switch()));

    final material = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Private (Invite)'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(material.color, AppColors.surfaceTransparent);
    final shadow = tester.widget<DecoratedBox>(
      _decoratedAround('Private (Invite)').first,
    );
    expect((shadow.decoration as BoxDecoration).boxShadow, isNull);
    expect(
      tester.widget<Text>(find.text('Private (Invite)')).style!.color,
      AppColors.textSoft,
    );
    expect(
      iconColor(tester, 'lock_14.svg'),
      const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
    );
  });

  testWidgets('when it is Private, the two looks are swapped', (tester) async {
    await tester.pumpWidget(cardPage(_switch(isPublic: false)));

    final on = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Private (Invite)'),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(on.color, AppColors.surfaceChip);
    expect(
      iconColor(tester, 'lock_14.svg'),
      const ColorFilter.mode(AppColors.actionPrimary, BlendMode.srcIn),
    );
    expect(
      iconColor(tester, 'globe_13.svg'),
      const ColorFilter.mode(AppColors.textSoft, BlendMode.srcIn),
    );
    expect(
      tester.widget<Text>(find.text('Public (Nearby)')).style!.color,
      AppColors.textSoft,
    );
  });

  testWidgets('the icons: a globe of 13.3, a lock of 10.7 x 14, 6 before the '
      'text, and the group is in the middle of the button', (tester) async {
    await tester.pumpWidget(cardPage(_switch()));

    final globe = iconNamed('globe_13.svg');
    expectSize(tester, globe, 13.3333, 13.3333);
    expect(
      tester.getRect(find.text('Public (Nearby)')).left -
          tester.getRect(globe).right,
      closeTo(6, 0.01),
    );
    final lock = iconNamed('lock_14.svg');
    expectSize(tester, lock, 10.6667, 14);
    expect(
      tester.getRect(find.text('Private (Invite)')).left -
          tester.getRect(lock).right,
      closeTo(6, 0.01),
    );
    final group = tester
        .getRect(globe)
        .expandToInclude(tester.getRect(find.text('Public (Nearby)')));
    expect(group.center.dx, closeTo(4 + 169 / 2, 0.01));
  });

  testWidgets(
    'the text is Inter SemiBold 14 with a line of 20 and a tracking of '
    '0.14',
    (tester) async {
      await tester.pumpWidget(cardPage(_switch()));

      for (final label in ['Public (Nearby)', 'Private (Invite)']) {
        final style = tester.widget<Text>(find.text(label)).style!;
        expect(style.fontFamily, AppText.bodyFont, reason: label);
        expect(style.fontWeight, FontWeight.w600, reason: label);
        expect(style.fontSize, 14, reason: label);
        expect(style.height, closeTo(20 / 14, 0.001), reason: label);
        expect(style.letterSpacing, 0.14, reason: label);
        expect(tester.getRect(find.text(label)).height, 20, reason: label);
      }
    },
  );

  testWidgets('a tap on a button calls onChanged with true (Public) or false '
      '(Private)', (tester) async {
    final calls = <bool>[];
    await tester.pumpWidget(cardPage(_switch(onChanged: calls.add)));

    await tester.tap(find.text('Private (Invite)'));
    await tester.tap(find.text('Public (Nearby)'));
    await tester.tap(find.text('Private (Invite)'));

    expect(calls, [false, true, false]);
  });

  testWidgets(
    'a screen reader hears two buttons of one group, with the one that '
    'is on selected',
    (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_switch()));

      final on = tester.getSemantics(find.bySemanticsLabel('Public (Nearby)'));
      final off = tester.getSemantics(
        find.bySemanticsLabel('Private (Invite)'),
      );
      expect(on.flagsCollection.isButton, isTrue);
      expect(on.flagsCollection.isSelected.toBoolOrNull(), isTrue);
      expect(off.flagsCollection.isButton, isTrue);
      expect(off.flagsCollection.isSelected.toBoolOrNull(), isFalse);
      expect(on.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(off.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      handle.dispose();
    },
  );
}

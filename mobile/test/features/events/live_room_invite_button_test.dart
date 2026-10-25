import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/events/live_room_invite_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The button *Invite* of the live room (mini phase 4.18). Figma `1:1461` (the second button of
// *Section - Room Actions*): 129.67 x 48, the chip color, corners of 12, 14 at the sides, 8
// between its parts, a number in Inter Semi Bold 14 (a line of 16, tracking 0.28).

Widget _button({VoidCallback? onPressed}) {
  // The page that holds the cards gives 350; the button takes only its own width.
  return Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: LiveRoomInviteButton.width,
      child: LiveRoomInviteButton(onPressed: onPressed),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('the button is 129.67 x 48 (the width of Figma)', (tester) async {
    await tester.pumpWidget(cardPage(_button()));

    expect(LiveRoomInviteButton.width, closeTo(129.6667, 0.0001));
    expectSize(tester, find.byType(LiveRoomInviteButton), 129.6667, 48);
  });

  testWidgets('it has the chip color and corners of 12, and no shadow', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_button()));

    final decoration = decorationAround(tester, find.text('Invite'));
    expect(decoration.color, AppColors.surfaceChip);
    expect(decoration.borderRadius, BorderRadius.circular(12));
    expect(decoration.boxShadow, isNull);
  });

  testWidgets('the person with a plus is 18 and cyan, 8 before the word', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_button()));

    final icon = iconNamed('user_round_plus.svg');
    expectSize(tester, icon, 18, 18);
    expect(
      iconColor(tester, 'user_round_plus.svg'),
      const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
    );
    expect(
      tester.getRect(find.text('Invite')).left - tester.getRect(icon).right,
      8,
    );
  });

  testWidgets('the word is Inter Semi Bold 14, a line of 16, tracking 0.28', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_button()));

    final style = styleOf(tester, 'Invite');
    expect(style.fontSize, 14);
    expect(style.fontWeight, FontWeight.w600);
    expect(style.height, closeTo(16 / 14, 0.001));
    expect(style.letterSpacing, 0.28);
    expect(tester.getRect(find.text('Invite')).height, 16);
  });

  testWidgets('the icon and the word are in the middle of the button', (
    tester,
  ) async {
    await tester.pumpWidget(cardPage(_button()));

    final button = tester.getRect(find.byType(LiveRoomInviteButton));
    final icon = tester.getRect(iconNamed('user_round_plus.svg'));
    final word = tester.getRect(find.text('Invite'));
    expect(icon.left - button.left, closeTo(button.right - word.right, 0.01));
    expect(icon.center.dy, 24);
    expect(word.center.dy, 24);
  });

  testWidgets('a tap calls onPressed; with none nothing happens', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(cardPage(_button(onPressed: () => taps++)));
    await tester.tap(find.text('Invite'));
    expect(taps, 1);

    await tester.pumpWidget(cardPage(_button()));
    await tester.tap(find.text('Invite'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a screen reader reads Invite friends and it is a button', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(cardPage(_button(onPressed: () {})));

    final node = tester.getSemantics(find.bySemanticsLabel('Invite friends'));
    expect(node.label, 'Invite friends');
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isEnabled.name, 'isTrue');
    handle.dispose();
  });
}

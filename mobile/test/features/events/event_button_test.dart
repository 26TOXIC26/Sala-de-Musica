import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/events/event_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The rounded button of the Events cards (mini phase 4.5): corners of 12, a text
// with an optional icon. The three buttons of Figma (*Join Room*, *Accept*,
// *Decline*) are made with it; their own numbers are tested with their cards.

EventButton _button({
  String label = 'Go',
  VoidCallback? onPressed,
  double height = 40,
  String? icon,
  Size? iconSize,
  double gap = 6,
  double padding = 16,
  List<BoxShadow>? shadows,
  Color background = AppColors.surfaceChip,
  Color foreground = AppColors.textSoft,
}) {
  return EventButton(
    label: label,
    onPressed: onPressed ?? () {},
    height: height,
    background: background,
    foreground: foreground,
    textStyle: AppText.body12Medium,
    iconAsset: icon,
    iconSize: iconSize,
    gap: gap,
    horizontalPadding: padding,
    shadows: shadows,
  );
}

/// The button in a row, so that it is as wide as its content (like *Decline*).
Widget _inRow(Widget button) => cardPage(Row(children: [button]));

void main() {
  setUpAll(loadAppFonts);

  testWidgets('has the height it is given, and the text plus the padding as '
      'its width', (tester) async {
    await tester.pumpWidget(_inRow(_button(height: 48, padding: 20)));

    final rect = tester.getRect(find.byType(InkWell));
    final text = tester.getRect(find.text('Go'));
    expect(rect.height, 48);
    expect(rect.width, closeTo(text.width + 40, 0.01));
    expect(text.left - rect.left, 20);
  });

  testWidgets('in an Expanded it takes the whole width and the content is in '
      'the middle', (tester) async {
    await tester.pumpWidget(
      cardPage(
        Row(
          children: [
            Expanded(
              child: _button(
                icon: 'assets/icons/check_11.svg',
                iconSize: const Size(10.8667, 8.0167),
                gap: 6,
              ),
            ),
          ],
        ),
      ),
    );

    expect(tester.getRect(find.byType(InkWell)).width, 350);
    final both = tester
        .getRect(iconNamed('check_11.svg'))
        .expandToInclude(tester.getRect(find.text('Go')));
    expect(both.center.dx, closeTo(175, 0.01));
  });

  testWidgets('the color, the corners and the shadow are the ones given', (
    tester,
  ) async {
    await tester.pumpWidget(
      _inRow(
        _button(
          background: AppColors.actionPrimary,
          shadows: AppShadows.floating,
        ),
      ),
    );

    final material = tester.widget<Material>(
      find.ancestor(of: find.text('Go'), matching: find.byType(Material)).first,
    );
    expect(material.color, AppColors.actionPrimary);
    expect(material.borderRadius, BorderRadius.circular(12));
    expect(
      tester.widget<InkWell>(find.byType(InkWell)).borderRadius,
      BorderRadius.circular(12),
    );
    expect(
      decorationAround(tester, find.text('Go')).boxShadow,
      AppShadows.floating,
    );
    expect(
      decorationAround(tester, find.text('Go')).borderRadius,
      BorderRadius.circular(12),
    );
  });

  testWidgets('with no shadow given there is none', (tester) async {
    await tester.pumpWidget(_inRow(_button()));

    expect(decorationAround(tester, find.text('Go')).boxShadow, isNull);
  });

  testWidgets('the text has the color of the foreground, not the one of the '
      'style', (tester) async {
    await tester.pumpWidget(
      _inRow(_button(foreground: AppColors.textOnPrimary)),
    );

    expect(styleOf(tester, 'Go').color, AppColors.textOnPrimary);
    expect(styleOf(tester, 'Go').fontSize, 12);
  });

  testWidgets('the icon has the size, the color and the gap that are given', (
    tester,
  ) async {
    await tester.pumpWidget(
      _inRow(
        _button(
          icon: 'assets/icons/join_room_17.svg',
          iconSize: const Size(16.6667, 10),
          gap: 8,
          foreground: AppColors.textOnPrimary,
        ),
      ),
    );

    final icon = iconNamed('join_room_17.svg');
    expectSize(tester, icon, 16.6667, 10);
    expect(
      iconColor(tester, 'join_room_17.svg'),
      const ColorFilter.mode(AppColors.textOnPrimary, BlendMode.srcIn),
    );
    expect(
      tester.getRect(find.text('Go')).left - tester.getRect(icon).right,
      closeTo(8, 0.01),
    );
    expect(
      tester.getRect(icon).left - tester.getRect(find.byType(InkWell)).left,
      16,
    );
  });

  testWidgets('with no icon there is none', (tester) async {
    await tester.pumpWidget(_inRow(_button()));

    expect(find.byType(Image), findsNothing);
    expect(iconNamed('check_11.svg'), findsNothing);
  });

  testWidgets('a tap calls onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_inRow(_button(onPressed: () => taps++)));

    await tester.tap(find.text('Go'));
    await tester.tap(find.byType(InkWell));
    expect(taps, 2);
  });

  testWidgets('a screen reader hears a button with the label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_inRow(_button(label: 'Accept')));

    final node = tester.getSemantics(find.bySemanticsLabel('Accept'));
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isEnabled.toBoolOrNull(), isTrue);
    handle.dispose();
  });

  testWidgets('a long label stays on one line', (tester) async {
    await tester.pumpWidget(
      cardPage(
        Row(
          children: [
            Expanded(
              child: _button(
                label:
                    'A very long label that does not fit in 100 pixels at all',
              ),
            ),
            const SizedBox(width: 250),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final text = tester.widget<Text>(find.textContaining('A very long label'));
    expect(text.maxLines, 1);
    expect(text.overflow, TextOverflow.ellipsis);
  });

  testWidgets('with no icon size the icon keeps the size of its file', (
    tester,
  ) async {
    await tester.pumpWidget(_inRow(_button(icon: 'assets/icons/check_11.svg')));

    expectSize(tester, iconNamed('check_11.svg'), 10.8667, 8.0167);
  });

  testWidgets('two buttons side by side are two separate nodes for a screen '
      'reader, each with only its own label', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      cardPage(
        Row(
          children: [
            Expanded(child: _button(label: 'Accept')),
            const SizedBox(width: 8),
            _button(label: 'Decline'),
          ],
        ),
      ),
    );

    final accept = tester.getSemantics(find.bySemanticsLabel('Accept'));
    final decline = tester.getSemantics(find.bySemanticsLabel('Decline'));
    expect(accept.label, 'Accept');
    expect(decline.label, 'Decline');
    expect(accept.id, isNot(decline.id));
    handle.dispose();
  });
}

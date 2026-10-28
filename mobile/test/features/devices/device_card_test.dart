import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/devices/device_card.dart';
import 'package:app/features/devices/devices_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/load_fonts.dart';

// The cards of the devices page (mini phase 7.3). The numbers come from the Figma frame
// "Delegated Music Control & Devices" (`1:2360`): the three cards are 350 wide, and a
// test reads the places inside the card (the card is at the top left).

DeviceCard _shared({VoidCallback? onRevoke, List<Widget>? delegates}) {
  return DeviceCard(
    look: DeviceCardLook.shared,
    name: 'Living Room Sonos Arc',
    line: 'Connected · Playing Midnight City',
    delegates:
        delegates ??
        [
          DelegateRow(
            name: 'Sara Chen',
            scopeText: 'Full playback + song choice',
            onRevoke: onRevoke ?? () {},
          ),
        ],
  );
}

DeviceCard _host({VoidCallback? onDelegate, String? footnote = 'This device'}) {
  return DeviceCard(
    look: DeviceCardLook.host,
    name: 'Maya’s Studio Monitors',
    line: 'Controlled by You (Host)',
    footnote: footnote,
    onDelegate: onDelegate ?? () {},
  );
}

DeviceCard _standby({VoidCallback? onRemove}) {
  return DeviceCard(
    look: DeviceCardLook.standby,
    name: 'Kitchen HomePod',
    line: 'Last seen 3 days ago',
    onRemove: onRemove,
  );
}

/// The box of the card itself (its color, corners and shadow).
BoxDecoration _cardBox(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(DeviceCard),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return box.decoration as BoxDecoration;
}

/// The square of the icon: the box around the picture [asset].
Rect _square(WidgetTester tester, String asset) {
  return tester.getRect(
    find
        .ancestor(of: iconNamed(asset), matching: find.byType(DecoratedBox))
        .first,
  );
}

/// [finder] is at [rect], to a hundredth of a pixel.
void _rect(WidgetTester tester, Finder finder, Rect rect) {
  final actual = tester.getRect(finder);
  expect(actual.left, closeTo(rect.left, 0.01), reason: 'left');
  expect(actual.top, closeTo(rect.top, 0.01), reason: 'top');
  expect(actual.width, closeTo(rect.width, 0.01), reason: 'width');
  expect(actual.height, closeTo(rect.height, 0.01), reason: 'height');
}

/// [finder] starts at ([x], [y]), to a hundredth of a pixel.
void _at(WidgetTester tester, Finder finder, double x, double y) {
  final topLeft = tester.getTopLeft(finder);
  expect(topLeft.dx, closeTo(x, 0.01), reason: 'x');
  expect(topLeft.dy, closeTo(y, 0.01), reason: 'y');
}

void main() {
  setUpAll(loadAppFonts);

  group('a shared device (Figma 1:2384)', () {
    testWidgets('is 166 high with one friend, in the chip color', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared()));

      _rect(
        tester,
        find.byType(DeviceCard),
        const Rect.fromLTWH(0, 0, 350, 166),
      );
      final box = _cardBox(tester);
      expect(box.color, AppColors.surfaceChip);
      expect(box.borderRadius, BorderRadius.circular(12));
      expect(box.boxShadow, AppShadows.floating);
      expect(
        find.ancestor(
          of: find.text('Living Room Sonos Arc'),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });

    testWidgets('the icon: a speaker in a square of 48 with a green dot', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared()));

      expect(
        _square(tester, 'speaker_box_20.svg'),
        const Rect.fromLTWH(16, 16, 48, 48),
      );
      final square = decorationAround(tester, iconNamed('speaker_box_20.svg'));
      expect(square.color, AppColors.surfaceCard);
      expect(square.borderRadius, BorderRadius.circular(8));
      _rect(
        tester,
        iconNamed('speaker_box_20.svg'),
        const Rect.fromLTWH(33, 30, 14, 20),
      );
      // The green dot: 14 at the top right, 4 out of the square, with a ring of 2 in
      // the color of the card, and a dark dot of 6 in its middle.
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is Container &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).color ==
                AppColors.statusSuccess,
      );
      _rect(tester, dot, const Rect.fromLTWH(54, 12, 14, 14));
      final ring = tester.widget<Container>(dot).decoration as BoxDecoration;
      expect(ring.shape, BoxShape.circle);
      expect(ring.boxShadow, const [
        BoxShadow(color: AppColors.surfaceChip, spreadRadius: 2),
      ]);
      final inner = find.descendant(
        of: dot,
        matching: find.byType(DecoratedBox),
      );
      _rect(tester, inner.last, const Rect.fromLTWH(58, 16, 6, 6));
      final innerBox =
          tester.widget<DecoratedBox>(inner.last).decoration as BoxDecoration;
      expect(innerBox.color, AppColors.textOnSuccess);
      expect(innerBox.shape, BoxShape.circle);
      expect(iconNamed('check_mark_7.svg'), findsNothing);
    });

    testWidgets('the name, the green pill Online and the line with a wifi', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared()));

      _at(tester, find.text('Living Room Sonos Arc'), 80, 16);
      expect(tester.getSize(find.text('Living Room Sonos Arc')).height, 24);
      final name = styleOf(tester, 'Living Room Sonos Arc');
      expect(name.fontFamily, 'Plus Jakarta Sans');
      expect(name.fontWeight, FontWeight.w600);
      expect(name.fontSize, 18);
      expect(name.height, 24 / 18);
      expect(name.letterSpacing, -0.09);
      expect(name.color, AppColors.textPrimary);

      final pillBox = find
          .ancestor(
            of: find.text('Online'),
            matching: find.byType(DecoratedBox),
          )
          .first;
      _at(tester, pillBox, 80, 44);
      expect(tester.getSize(pillBox).height, 20);
      _at(tester, find.text('Online'), 88, 46);
      final pill = decorationAround(tester, find.text('Online'));
      expect(pill.color, AppColors.surfaceSuccessDeep);
      expect(pill.borderRadius, BorderRadius.circular(999));
      final online = styleOf(tester, 'Online');
      expect(online.color, AppColors.textSuccessSoft);
      expect(online.fontWeight, FontWeight.w500);
      expect(online.fontSize, 12);
      expect(online.height, 16 / 12);
      expect(online.letterSpacing, 0.24);

      _rect(
        tester,
        iconNamed('wifi_12.svg'),
        const Rect.fromLTWH(80, 70.75, 12, 8.5),
      );
      _at(tester, find.text('Connected · Playing Midnight City'), 96, 66);
      final line = styleOf(tester, 'Connected · Playing Midnight City');
      expect(line.fontWeight, FontWeight.w400);
      expect(line.fontSize, 12);
      expect(line.height, 18 / 12);
      expect(line.letterSpacing, 0.12);
      expect(line.color, AppColors.textSoft);
      expect(iconNamed('broadcast_10.svg'), findsNothing);
    });

    testWidgets('the friend is 16 under the top part, 318 wide', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared()));

      _rect(
        tester,
        find.byType(DelegateRow),
        const Rect.fromLTWH(16, 100, 318, 50),
      );
    });

    testWidgets('two friends are 16 apart, and the card grows', (tester) async {
      await tester.pumpWidget(
        cardPage(
          _shared(
            delegates: [
              DelegateRow(name: 'Sara Chen', scopeText: 'A', onRevoke: () {}),
              DelegateRow(name: 'Bob', scopeText: 'B', onRevoke: () {}),
            ],
          ),
        ),
      );

      expect(tester.getRect(find.byType(DelegateRow).at(1)).top, 166);
      expect(tester.getSize(find.byType(DeviceCard)).height, 232);
    });

    testWidgets('with no friend and no button, it is only the top part', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared(delegates: const [])));

      expect(tester.getSize(find.byType(DeviceCard)).height, 100);
      expect(find.byType(DelegateControlButton), findsNothing);
      expect(find.byType(RemoveDeviceButton), findsNothing);
    });

    testWidgets('a long name and a long line end with … on one line', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          const DeviceCard(
            look: DeviceCardLook.shared,
            name: 'A very very long name of a device that never ends at all',
            line: 'Connected · Playing a very long song title of a long album',
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      for (final text in [
        'A very very long name of a device that never ends at all',
        'Connected · Playing a very long song title of a long album',
      ]) {
        final widget = tester.widget<Text>(find.text(text));
        expect(widget.maxLines, 1);
        expect(widget.overflow, TextOverflow.ellipsis);
        expect(tester.getRect(find.text(text)).right, lessThanOrEqualTo(334));
      }
    });

    testWidgets('the sign goes out of the square: the square does not cut it', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_shared()));

      final stack = tester.widget<Stack>(
        find
            .ancestor(
              of: iconNamed('speaker_box_20.svg'),
              matching: find.byType(Stack),
            )
            .first,
      );
      expect(stack.clipBehavior, Clip.none);
    });

    testWidgets('a screen reader hears the words of a connected card, which is '
        'not a picture', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final card in [_shared(delegates: const []), _host()]) {
        await tester.pumpWidget(cardPage(card));
        final group = tester.getSemantics(find.byType(DeviceCard));
        expect(group.label, contains('Online'));
        expect(group.label, contains(card.line));
        expect(group.getSemanticsData().flagsCollection.isImage, isFalse);
      }
      semantics.dispose();
    });

    testWidgets('a screen reader hears the name as a heading, in the group of '
        'the card', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(cardPage(_shared()));

      expect(
        tester.getSemantics(find.byType(DeviceCard)).rect.size,
        const Size(350, 166),
      );

      expect(
        tester.getSemantics(find.text('Living Room Sonos Arc')),
        matchesSemantics(label: 'Living Room Sonos Arc', isHeader: true),
      );
      semantics.dispose();
    });
  });

  group('a device of its owner only (Figma 1:2418)', () {
    testWidgets('is 156 high, in the card color', (tester) async {
      await tester.pumpWidget(cardPage(_host()));

      _rect(
        tester,
        find.byType(DeviceCard),
        const Rect.fromLTWH(0, 0, 350, 156),
      );
      final box = _cardBox(tester);
      expect(box.color, AppColors.surfaceCard);
      expect(box.borderRadius, BorderRadius.circular(12));
      expect(box.boxShadow, AppShadows.floating);
    });

    testWidgets(
      'the icon: a teal square with a cyan tick at the bottom right',
      (tester) async {
        await tester.pumpWidget(cardPage(_host()));

        expect(
          _square(tester, 'studio_monitor_20.svg'),
          const Rect.fromLTWH(16, 16, 48, 48),
        );
        final square = decorationAround(
          tester,
          iconNamed('studio_monitor_20.svg'),
        );
        expect(square.color, AppColors.effectTealGlow);
        expect(square.borderRadius, BorderRadius.circular(8));
        _rect(
          tester,
          iconNamed('studio_monitor_20.svg'),
          const Rect.fromLTWH(30, 32, 20, 16),
        );
        final tick = find
            .ancestor(
              of: iconNamed('check_mark_7.svg'),
              matching: find.byType(Container),
            )
            .first;
        _rect(tester, tick, const Rect.fromLTWH(54, 54, 14, 14));
        final sign = tester.widget<Container>(tick).decoration as BoxDecoration;
        expect(sign.color, AppColors.actionPrimary);
        expect(sign.shape, BoxShape.circle);
        expect(sign.boxShadow, const [
          BoxShadow(color: AppColors.surfaceCard, spreadRadius: 2),
        ]);
        final check = tester.getRect(iconNamed('check_mark_7.svg'));
        expect(check.center.dx, closeTo(61, 0.01));
        expect(check.center.dy, closeTo(61, 0.01));
        expect(check.width, closeTo(6.7917, 0.001));
        expect(check.height, closeTo(5.0104, 0.001));
      },
    );

    testWidgets(
      'its line has the small broadcast sign, and its pill is green',
      (tester) async {
        await tester.pumpWidget(cardPage(_host()));

        _rect(
          tester,
          iconNamed('broadcast_10.svg'),
          const Rect.fromLTWH(80, 71.4625, 10, 7.075),
        );
        _at(tester, find.text('Controlled by You (Host)'), 94, 66);
        expect(iconNamed('wifi_12.svg'), findsNothing);
        expect(
          decorationAround(tester, find.text('Online')).color,
          AppColors.surfaceSuccessDeep,
        );
      },
    );

    testWidgets('the last row: a green dot, the footnote, Delegate Control', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(_host(onDelegate: () => taps++)));

      final button = find.byType(DelegateControlButton);
      final rect = tester.getRect(button);
      expect(rect.right, closeTo(334, 0.01));
      expect(rect.top, closeTo(104, 0.01));
      expect(rect.height, closeTo(36, 0.01));
      // One line of 18, in the middle of the row of 36 (Figma: two lines of 18).
      _at(tester, find.text('This device'), 30.11, 113);
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is SizedBox && widget.width == 6.11 && widget.height == 8,
      );
      _rect(tester, dot, const Rect.fromLTWH(16, 118, 6.11, 8));
      final dotBox =
          tester
                  .widget<DecoratedBox>(
                    find.descendant(
                      of: dot,
                      matching: find.byType(DecoratedBox),
                    ),
                  )
                  .decoration
              as BoxDecoration;
      expect(dotBox.color, AppColors.statusSuccess);
      expect(dotBox.borderRadius, BorderRadius.circular(999));
      final note = tester.widget<Text>(find.text('This device'));
      expect(note.maxLines, 2);
      expect(note.overflow, TextOverflow.ellipsis);
      expect(note.style!.color, AppColors.textSoft);
      expect(note.style!.fontSize, 12);
      expect(note.style!.letterSpacing, 0.12);

      await tester.tap(button);
      expect(taps, 1);
    });

    testWidgets('a long footnote stops 8 before Delegate Control', (
      tester,
    ) async {
      const long =
          'A long note about this device that goes on and on, on two lines';
      await tester.pumpWidget(
        cardPage(
          DeviceCard(
            look: DeviceCardLook.host,
            name: 'Pixel 8',
            line: 'Controlled by You (Host)',
            footnote: long,
            onDelegate: () {},
          ),
        ),
      );

      final button = tester.getRect(find.byType(DelegateControlButton));
      expect(
        tester.getRect(find.text(long)).right,
        closeTo(button.left - 8, 0.01),
      );
    });

    testWidgets('without a footnote, Delegate Control stays on the right', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_host(footnote: null)));

      expect(
        tester.getRect(find.byType(DelegateControlButton)).right,
        closeTo(334, 0.01),
      );
      expect(find.text('This device'), findsNothing);
      expect(tester.getSize(find.byType(DeviceCard)).height, 156);
    });
  });

  group('a device in standby (Figma 1:2451)', () {
    testWidgets('is 98 high, dim, with no shadow', (tester) async {
      await tester.pumpWidget(cardPage(_standby(onRemove: () {})));

      _rect(
        tester,
        find.byType(DeviceCard),
        const Rect.fromLTWH(0, 0, 350, 98),
      );
      final box = _cardBox(tester);
      expect(box.color, AppColors.surfaceTextField);
      expect(box.borderRadius, BorderRadius.circular(12));
      expect(box.boxShadow, isNull);
      final dim = tester.widget<Opacity>(
        find.ancestor(
          of: find.text('Kitchen HomePod'),
          matching: find.byType(Opacity),
        ),
      );
      expect(dim.opacity, 0.85);
    });

    testWidgets('the icon, the name with the pill under it, and the line', (
      tester,
    ) async {
      await tester.pumpWidget(cardPage(_standby(onRemove: () {})));

      expect(
        _square(tester, 'antenna_20.svg'),
        const Rect.fromLTWH(16, 25, 48, 48),
      );
      final square = decorationAround(tester, iconNamed('antenna_20.svg'));
      expect(square.color, AppColors.surfaceChip);
      expect(square.borderRadius, BorderRadius.circular(8));
      _rect(
        tester,
        iconNamed('antenna_20.svg'),
        const Rect.fromLTWH(30, 39, 20, 20),
      );
      _at(tester, find.text('Kitchen HomePod'), 80, 16);
      // The name and the pill do not fit side by side (like Figma): the pill goes 4
      // under the name.
      _at(tester, find.text('Standby'), 88, 46);
      final pill = decorationAround(tester, find.text('Standby'));
      expect(pill.color, AppColors.surfaceChip);
      expect(pill.borderRadius, BorderRadius.circular(999));
      expect(styleOf(tester, 'Standby').color, AppColors.textMuted);
      _at(tester, find.text('Last seen 3 days ago'), 80, 64);
      expect(find.text('Online'), findsNothing);
      expect(iconNamed('wifi_12.svg'), findsNothing);
      expect(iconNamed('broadcast_10.svg'), findsNothing);
      expect(iconNamed('check_mark_7.svg'), findsNothing);
    });

    testWidgets('a short name has its pill on its right', (tester) async {
      await tester.pumpWidget(
        cardPage(
          DeviceCard(
            look: DeviceCardLook.standby,
            name: 'iPad',
            line: 'Last seen today',
            onRemove: () {},
          ),
        ),
      );

      final name = tester.getRect(find.text('iPad'));
      final pill = tester.getRect(
        find
            .ancestor(
              of: find.text('Standby'),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(pill.left, closeTo(name.right + 8.5, 0.01));
      expect(pill.center.dy, closeTo(name.center.dy, 0.01));
    });

    testWidgets('the round button removes it', (tester) async {
      var taps = 0;
      await tester.pumpWidget(cardPage(_standby(onRemove: () => taps++)));

      _rect(
        tester,
        find.byType(RemoveDeviceButton),
        const Rect.fromLTWH(296.33, 29, 37.67, 40),
      );
      await tester.tap(find.byType(RemoveDeviceButton));
      expect(taps, 1);
    });

    testWidgets('while it is removed, the round button is pale', (
      tester,
    ) async {
      await tester.pumpWidget(
        cardPage(
          DeviceCard(
            look: DeviceCardLook.standby,
            name: 'Kitchen HomePod',
            line: 'Last seen 3 days ago',
            onRemove: () {},
            removing: true,
          ),
        ),
      );

      expect(
        tester
            .widget<RemoveDeviceButton>(find.byType(RemoveDeviceButton))
            .onPressed,
        isNull,
      );
    });

    testWidgets('without onRemove, no round button', (tester) async {
      await tester.pumpWidget(cardPage(_standby()));

      expect(find.byType(RemoveDeviceButton), findsNothing);
    });
  });
}

import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_shadows.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The row of filter chips of the Events tab (mini phase 4.4). The numbers come from
// the Figma frame "Music Room — Events Discovery" (`1:502`): the row is 36 high, each
// chip is 32 high, a pill, 12 at the sides, 6 apart, and the row starts 20 from the
// left edge.

Widget _page(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 390, child: child),
      ),
    ),
  );
}

/// The chip with the word [label] (the part that has the color).
Finder _chip(String label) {
  return find.ancestor(of: find.text(label), matching: find.byType(Material));
}

Color _colorOf(WidgetTester tester, String label) {
  return tester.widget<Material>(_chip(label).first).color!;
}

void main() {
  setUpAll(loadAppFonts);

  group('EventFilterBar', () {
    testWidgets('has the five filters, in the order of the enum', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      expect(
        [for (final filter in EventFilter.values) filter.label],
        ['Live now', 'Nearby', 'Starting soon', 'Public', 'Invite-only'],
      );
      // The first four are on the screen (the last one is cut by the edge).
      for (final label in ['Live now', 'Nearby', 'Starting soon', 'Public']) {
        expect(find.text(label), findsOneWidget);
      }
    });

    testWidgets('is 36 high; the chips are 32 high, 6 apart, from x 20', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      expect(
        tester.getRect(find.byType(EventFilterBar)),
        const Rect.fromLTWH(0, 0, 390, 36),
      );
      final live = tester.getRect(_chip('Live now').first);
      final nearby = tester.getRect(_chip('Nearby').first);
      final soon = tester.getRect(_chip('Starting soon').first);
      expect(live.left, 20);
      expect(live.top, 2);
      expect(live.height, 32);
      expect(nearby.left - live.right, 6);
      expect(nearby.height, 32);
      expect(soon.left - nearby.right, 6);
    });

    testWidgets('a chip has 12 pixels at each side of the word', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      final chip = tester.getRect(_chip('Public').first);
      final word = tester.getRect(find.text('Public'));
      expect(word.left - chip.left, 12);
      expect(chip.right - word.right, 12);
      expect(word.height, 16);
    });

    testWidgets('a chip that is on is cyan with a dark word and a shadow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(
          EventFilterBar(
            selected: const {EventFilter.liveNow},
            onToggle: (_) {},
          ),
        ),
      );

      expect(_colorOf(tester, 'Live now'), AppColors.actionPrimary);
      expect(
        tester.widget<Text>(find.text('Live now')).style!.color,
        AppColors.textOnPrimary,
      );
      expect(_colorOf(tester, 'Nearby'), AppColors.surfaceCard);
      expect(
        tester.widget<Text>(find.text('Nearby')).style!.color,
        AppColors.textSoft,
      );

      // Only the chip that is on has the light shadow.
      BoxDecoration decorationOf(String label) {
        final box = tester.widget<DecoratedBox>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(DecoratedBox),
              )
              .last,
        );
        return box.decoration as BoxDecoration;
      }

      expect(decorationOf('Live now').boxShadow, AppShadows.subtle);
      expect(decorationOf('Nearby').boxShadow, isNull);
    });

    testWidgets('a chip is a pill: the color and the shadow follow its shape', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      expect(
        tester.widget<Material>(_chip('Nearby').first).shape,
        const StadiumBorder(),
      );
      final box = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.text('Nearby'),
              matching: find.byType(DecoratedBox),
            )
            .last,
      );
      expect(
        (box.decoration as BoxDecoration).borderRadius,
        BorderRadius.circular(999),
      );
      final ink = tester.widget<InkWell>(
        find.ancestor(of: find.text('Nearby'), matching: find.byType(InkWell)),
      );
      expect(ink.customBorder, const StadiumBorder());
    });

    testWidgets('the word is Inter Medium 12 — 16 with a tracking of 0.24', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      final style = tester.widget<Text>(find.text('Public')).style!;
      expect(style.fontFamily, AppText.bodyFont);
      expect(style.fontSize, 12);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.height, closeTo(16 / 12, 0.001));
      expect(style.letterSpacing, 0.24);
    });

    testWidgets('Live now has a green dot of 8, Nearby a green radar of 13', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      // The dot: 8 x 8, green, 6 before the word.
      final dot = find.byWidgetPredicate(
        (widget) =>
            widget is DecoratedBox &&
            widget.decoration is BoxDecoration &&
            (widget.decoration as BoxDecoration).shape == BoxShape.circle,
      );
      expect(dot, findsOneWidget);
      expect(tester.getSize(dot), const Size(8, 8));
      expect(
        (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
        AppColors.statusSuccess,
      );
      expect(
        tester.getRect(find.text('Live now')).left - tester.getRect(dot).right,
        6,
      );

      // The radar: 13.33 x 13.33, 4 before the word.
      final radar = find.byType(SvgPicture);
      expect(radar, findsOneWidget);
      expect(tester.getSize(radar), const Size.square(13.3333));
      final picture = tester.widget<SvgPicture>(radar);
      expect(
        (picture.bytesLoader as SvgAssetLoader).assetName,
        'assets/icons/radar_13.svg',
      );
      expect(
        picture.colorFilter,
        const ColorFilter.mode(AppColors.statusSuccess, BlendMode.srcIn),
      );
      expect(
        tester.getRect(find.text('Nearby')).left - tester.getRect(radar).right,
        closeTo(4, 0.01),
      );
      // The other chips have nothing before the word.
      final soon = tester.getRect(_chip('Starting soon').first);
      expect(tester.getRect(find.text('Starting soon')).left - soon.left, 12);
    });

    testWidgets('a tap on a chip gives its filter to onToggle', (tester) async {
      final taps = <EventFilter>[];
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: taps.add)),
      );

      await tester.tap(find.text('Nearby'));
      await tester.tap(find.text('Public'));
      await tester.tap(find.text('Nearby'));

      expect(taps, [
        EventFilter.nearby,
        EventFilter.public,
        EventFilter.nearby,
      ]);
    });

    testWidgets('a chip is a button; it says if it is on', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        _page(
          EventFilterBar(
            selected: const {EventFilter.liveNow},
            onToggle: (_) {},
          ),
        ),
      );

      final on = tester.getSemantics(find.text('Live now'));
      expect(on.label, 'Live now');
      expect(on.flagsCollection.isButton, isTrue);
      expect(on.flagsCollection.isSelected.toBoolOrNull(), isTrue);
      final off = tester.getSemantics(find.text('Nearby'));
      expect(off.label, 'Nearby');
      expect(off.flagsCollection.isButton, isTrue);
      expect(off.flagsCollection.isSelected.toBoolOrNull(), isFalse);
      handle.dispose();
    });

    testWidgets('scrolls sideways: the last chip comes in, and the first one '
        'goes out', (tester) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      // At the start the last chip is cut by the right edge of the screen.
      final before = tester.getRect(_chip('Invite-only').first);
      expect(before.right, greaterThan(390));
      expect(tester.getRect(_chip('Live now').first).left, 20);

      await tester.drag(find.byType(EventFilterBar), const Offset(-300, 0));
      await tester.pumpAndSettle();

      // At the end the last chip is whole, with 20 pixels to the edge.
      final after = tester.getRect(_chip('Invite-only').first);
      expect(after.right, 370);
      // The first chip is cut by the left edge now.
      expect(tester.getRect(_chip('Live now').first).left, lessThan(0));
    });

    testWidgets('the wheel of a mouse (sideways) also scrolls it', (
      tester,
    ) async {
      await tester.pumpWidget(
        _page(EventFilterBar(selected: const {}, onToggle: (_) {})),
      );

      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(const Offset(200, 18)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(60, 0)));
      await tester.pumpAndSettle();

      expect(tester.getRect(_chip('Live now').first).left, -40);
    });
  });
}

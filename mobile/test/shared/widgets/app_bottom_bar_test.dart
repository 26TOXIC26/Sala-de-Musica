import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

const _labels = ['Home', 'Events', 'Playlists', 'Profile'];

/// Puts the bar at the bottom of a page, like the app does.
Widget _page({
  int currentIndex = 0,
  ValueChanged<int>? onTap,
  Widget? miniPlayer,
}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      bottomNavigationBar: AppBottomBar(
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
        miniPlayer: miniPlayer,
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('shows the 4 tabs of the design, from left to right', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final xs = <double>[];
    for (final label in _labels) {
      expect(find.text(label), findsOneWidget, reason: label);
      xs.add(tester.getCenter(find.text(label)).dx);
    }
    // Each tab is more to the right than the one before.
    for (var i = 1; i < xs.length; i++) {
      expect(xs[i], greaterThan(xs[i - 1]), reason: _labels[i]);
    }
  });

  testWidgets('the open tab is cyan and the others are soft grey', (
    tester,
  ) async {
    await tester.pumpWidget(_page(currentIndex: 2));

    // The names.
    Color? labelColor(String label) =>
        tester.widget<Text>(find.text(label)).style?.color;
    expect(labelColor('Playlists'), AppColors.actionPrimary);
    for (final other in ['Home', 'Events', 'Profile']) {
      expect(labelColor(other), AppColors.textSoft, reason: other);
    }

    // The icons follow the same rule.
    final icons = tester
        .widgetList<SvgPicture>(find.byType(SvgPicture))
        .toList();
    expect(icons.length, 4);
    for (var i = 0; i < icons.length; i++) {
      final expected = i == 2 ? AppColors.actionPrimary : AppColors.textSoft;
      expect(
        icons[i].colorFilter,
        ColorFilter.mode(expected, BlendMode.srcIn),
        reason: _labels[i],
      );
    }
  });

  testWidgets('the icons have the size of the icons in Figma', (tester) async {
    await tester.pumpWidget(_page());

    final sizes = tester
        .widgetList<SvgPicture>(find.byType(SvgPicture))
        .map((icon) => (icon.width, icon.height))
        .toList();
    // Home 16x18, Events 18x20, Playlists 19x14, Profile 16x16.
    expect(sizes, [(16.0, 18.0), (18.0, 20.0), (19.0, 14.0), (16.0, 16.0)]);
  });

  testWidgets('a tap on a tab says which tab it is (0 to 3)', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_page(onTap: taps.add));

    for (final label in _labels) {
      await tester.tap(find.text(label));
    }

    expect(taps, [0, 1, 2, 3]);
  });

  testWidgets('every tab is at least 44 x 44 pixels (the size of a finger)', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    final tabs = find.byType(InkWell);
    expect(tabs, findsNWidgets(4));
    for (var i = 0; i < 4; i++) {
      final size = tester.getSize(tabs.at(i));
      expect(size.width, greaterThanOrEqualTo(44), reason: _labels[i]);
      expect(size.height, greaterThanOrEqualTo(44), reason: _labels[i]);
    }
  });

  testWidgets('the bar is 68 pixels high: 4 of space and a row of 64', (
    tester,
  ) async {
    await tester.pumpWidget(_page());

    // Figma: the wrapper has 4 pixels on top, and the `Nav` is 64 pixels high.
    expect(tester.getSize(find.byType(AppBottomBar)).height, 68);
  });

  testWidgets('a screen reader hears the name, and which tab is open', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(_page(currentIndex: 1));

    for (final label in _labels) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    expect(
      tester.getSemantics(find.bySemanticsLabel('Events')),
      matchesSemantics(
        label: 'Events',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasEnabledState: false,
        isFocusable: false,
      ),
    );
    semantics.dispose();
  });

  group('the look of Sala de Musica', () {
    Future<void> phone(WidgetTester tester, {int currentIndex = 0}) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_page(currentIndex: currentIndex));
    }

    Finder tab(String label) => find
        .ancestor(of: find.text(label), matching: find.byType(InkWell))
        .first;

    AnimatedContainer pill(WidgetTester tester, String label) =>
        tester.widget<AnimatedContainer>(
          find
              .descendant(
                of: tab(label),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        );

    testWidgets('the four tabs have the same width: 12 of room at each side, '
        'a quarter of the rest each', (tester) async {
      await phone(tester);

      const width = (390 - 24) / 4;
      for (final entry in _labels.indexed) {
        final rect = tester.getRect(tab(entry.$2));
        expect(rect.width, width, reason: entry.$2);
        expect(rect.left, 12 + entry.$1 * width, reason: entry.$2);
        expect(rect.height, 64, reason: entry.$2);
      }
    });

    testWidgets('the four icons and the four names are each on one line (every '
        'icon is in a box of 24)', (tester) async {
      await phone(tester);

      final nameTops = {
        for (final label in _labels) tester.getTopLeft(find.text(label)).dy,
      };
      expect(nameTops, hasLength(1));
      final iconCenters = {
        for (final label in _labels)
          tester
              .getCenter(
                find.descendant(
                  of: tab(label),
                  matching: find.byType(SvgPicture),
                ),
              )
              .dy,
      };
      expect(iconCenters, hasLength(1));
    });

    testWidgets('the open tab has a teal pill of 56 x 28 behind its icon and a '
        'semi bold name; the others have none', (tester) async {
      await phone(tester, currentIndex: 1);

      final open = pill(tester, 'Events');
      expect(
        tester.getSize(
          find
              .descendant(
                of: tab('Events'),
                matching: find.byType(AnimatedContainer),
              )
              .first,
        ),
        const Size(56, 28),
      );
      expect(
        (open.decoration! as BoxDecoration).color,
        AppColors.surfaceTealTint,
      );
      expect(
        (open.decoration! as BoxDecoration).borderRadius,
        BorderRadius.circular(14),
      );
      expect(
        tester.widget<Text>(find.text('Events')).style!.fontWeight,
        FontWeight.w600,
      );
      for (final label in ['Home', 'Playlists', 'Profile']) {
        expect(
          (pill(tester, label).decoration! as BoxDecoration).color,
          AppColors.surfaceTransparent,
          reason: label,
        );
        expect(
          tester.widget<Text>(find.text(label)).style!.fontWeight,
          FontWeight.w500,
          reason: label,
        );
      }
    });

    testWidgets('a thin line marks the top of the bar', (tester) async {
      await phone(tester);

      final lines = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(AppBottomBar),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .where((decoration) => decoration.border != null);
      expect(lines, hasLength(1));
      expect(
        (lines.single.border! as Border).top.color,
        AppColors.borderSubtle,
      );
    });
  });

  group('with a mini player above the tabs (3.4)', () {
    // A card of 64 with 4 of room under it, as `MiniPlayerBar` makes it.
    const player = Padding(
      padding: EdgeInsets.only(bottom: 4),
      child: SizedBox(key: Key('player'), height: 64),
    );

    testWidgets('the bar is 136 high: 4, the card of 64, 4, the row of 64', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_page(miniPlayer: player));

      expect(tester.getSize(find.byType(AppBottomBar)).height, 136);
      final card = tester.getRect(find.byKey(const Key('player')));
      expect(card.top, tester.getRect(find.byType(AppBottomBar)).top + 4);
      // The card is as wide as the bar inside its 20 pixels of room.
      expect(card.left, 20);
      expect(card.width, 350);
    });

    testWidgets('the tabs are where they were without it (at the bottom)', (
      tester,
    ) async {
      await tester.pumpWidget(_page());
      final before = [
        for (final label in _labels) tester.getRect(find.text(label)),
      ];

      await tester.pumpWidget(_page(miniPlayer: player));
      final after = [
        for (final label in _labels) tester.getRect(find.text(label)),
      ];

      expect(after, before);
      // The card is above the first line of the tabs.
      expect(
        tester.getRect(find.byKey(const Key('player'))).bottom,
        lessThan(tester.getRect(find.byType(InkWell).first).top),
      );
    });

    testWidgets('it is inside the blur, so the page shows blurred under it', (
      tester,
    ) async {
      await tester.pumpWidget(_page(miniPlayer: player));

      expect(
        find.descendant(
          of: find.byType(BackdropFilter),
          matching: find.byKey(const Key('player')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('the tabs still work', (tester) async {
      final taps = <int>[];
      await tester.pumpWidget(_page(miniPlayer: player, onTap: taps.add));

      await tester.tap(find.text('Playlists'));

      expect(taps, [2]);
    });
  });
}

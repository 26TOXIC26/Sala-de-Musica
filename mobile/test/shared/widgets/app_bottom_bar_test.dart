import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

const _labels = ['Home', 'Events', 'Playlists', 'Profile'];

/// Puts the bar at the bottom of a page, like the app does.
Widget _page({int currentIndex = 0, ValueChanged<int>? onTap}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      bottomNavigationBar: AppBottomBar(
        currentIndex: currentIndex,
        onTap: onTap ?? (_) {},
      ),
    ),
  );
}

void main() {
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
}

import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

// Small helpers for the tests of the Events cards (mini phase 4.5). Every card is
// 350 wide in Figma (a phone of 390 with 20 on each side), so a test draws it in a
// box of 350 at the top left: then the places that a test reads are the places in
// the card.

/// Draws [child] 350 wide at the top left of the screen.
Widget cardPage(Widget child) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 350, child: child),
      ),
    ),
  );
}

/// The SVG icon that shows the file [name] (for example `radar_13.svg`).
Finder iconNamed(String name) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture &&
        widget.bytesLoader is SvgAssetLoader &&
        (widget.bytesLoader as SvgAssetLoader).assetName ==
            'assets/icons/$name',
  );
}

/// The color filter of the SVG icon [name].
ColorFilter? iconColor(WidgetTester tester, String name) {
  return tester.widget<SvgPicture>(iconNamed(name)).colorFilter;
}

/// The style of the text [text]. A line that has the name of a person as a link (mini phase 8.5)
/// is a `Text.rich`: its style is the one of its first piece.
TextStyle styleOf(WidgetTester tester, String text) {
  final widget = tester.widget<Text>(find.text(text));
  return widget.style ?? widget.textSpan!.style!;
}

/// The nearest box that draws a color or a shadow around [of] (a pill, a card...).
BoxDecoration decorationAround(WidgetTester tester, Finder of) {
  final box = tester.widget<DecoratedBox>(
    find.ancestor(of: of, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

/// Checks the size of [finder] to a thousandth of a pixel (the icons have sizes
/// like 16.6667).
void expectSize(
  WidgetTester tester,
  Finder finder,
  double width,
  double height,
) {
  final size = tester.getSize(finder);
  expect(size.width, closeTo(width, 0.001));
  expect(size.height, closeTo(height, 0.001));
}

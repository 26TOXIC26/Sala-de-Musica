import 'package:app/app/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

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

Finder iconNamed(String name) {
  return find.byWidgetPredicate(
    (widget) =>
        widget is SvgPicture &&
        widget.bytesLoader is SvgAssetLoader &&
        (widget.bytesLoader as SvgAssetLoader).assetName ==
            'assets/icons/$name',
  );
}

ColorFilter? iconColor(WidgetTester tester, String name) {
  return tester.widget<SvgPicture>(iconNamed(name)).colorFilter;
}

TextStyle styleOf(WidgetTester tester, String text) {
  final widget = tester.widget<Text>(find.text(text));
  return widget.style ?? widget.textSpan!.style!;
}

BoxDecoration decorationAround(WidgetTester tester, Finder of) {
  final box = tester.widget<DecoratedBox>(
    find.ancestor(of: of, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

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

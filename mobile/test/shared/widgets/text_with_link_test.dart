import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/text_with_link.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The numbers come from the "Copy" text at the end of the Register and Log in
// pages of Figma (Body/12/Regular — 18, and the link in Body/12/Medium — 18).

/// Puts the widget in a page that is [width] pixels wide.
Widget _page(Widget child, {double width = 350}) {
  return MaterialApp(
    theme: AppTheme.dark,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: width, child: child),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  Finder sentence() =>
      find.text('New here? Create account', findRichText: true);

  testWidgets('shows the sentence and the link as one text', (tester) async {
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'New here? ',
          linkLabel: 'Create account',
          onPressed: () {},
        ),
      ),
    );

    expect(sentence(), findsOneWidget);
    // One line of 18 pixels, as wide as the space it has, in the middle.
    final box = tester.getRect(sentence());
    expect(box.height, 18);
    expect(box.width, 350);
  });

  testWidgets('the sentence is soft and Regular, the link is cyan and Medium', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'New here? ',
          linkLabel: 'Create account',
          onPressed: () {},
        ),
      ),
    );

    final text = tester.widget<Text>(
      find.ancestor(of: sentence(), matching: find.byType(Text)).first,
    );
    final root = text.textSpan! as TextSpan;
    final pieces = root.children!.cast<TextSpan>();

    expect(root.style!.color, AppColors.textSoft);
    expect(root.style!.fontWeight, FontWeight.w400);
    expect(root.style!.fontSize, 12);
    expect(pieces.map((s) => s.text), ['New here? ', 'Create account']);
    expect(pieces.last.style!.color, AppColors.accentCyan);
    expect(pieces.last.style!.fontWeight, FontWeight.w500);
    expect(pieces.last.recognizer, isA<TapGestureRecognizer>());
    // The first part is not a link.
    expect(pieces.first.recognizer, isNull);
  });

  testWidgets('a tap on the link calls the action, and a tap on the sentence '
      'does not', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'New here? ',
          linkLabel: 'Create account',
          onPressed: () => taps++,
        ),
      ),
    );

    await tester.tapOnText(find.textRange.ofSubstring('New here?'));
    expect(taps, 0);

    await tester.tapOnText(find.textRange.ofSubstring('Create account'));
    expect(taps, 1);
  });

  testWidgets('a new action is used at once after a rebuild', (tester) async {
    var first = 0;
    var second = 0;
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'New here? ',
          linkLabel: 'Create account',
          onPressed: () => first++,
        ),
      ),
    );
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'New here? ',
          linkLabel: 'Create account',
          onPressed: () => second++,
        ),
      ),
    );

    await tester.tapOnText(find.textRange.ofSubstring('Create account'));

    expect(first, 0);
    expect(second, 1);
  });

  testWidgets('on a narrow screen it goes on two lines, without an overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _page(
        TextWithLink(
          text: 'Already have an account? ',
          linkLabel: 'Log in',
          onPressed: () {},
        ),
        width: 120,
      ),
    );

    final box = tester.getRect(
      find.text('Already have an account? Log in', findRichText: true),
    );
    expect(box.height, 36); // 2 lines of 18
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving the page throws the tap listener away without a '
      'problem', (tester) async {
    await tester.pumpWidget(
      _page(TextWithLink(text: 'a ', linkLabel: 'b', onPressed: () {})),
    );

    await tester.pumpWidget(const SizedBox.shrink());

    expect(tester.takeException(), isNull);
  });
}

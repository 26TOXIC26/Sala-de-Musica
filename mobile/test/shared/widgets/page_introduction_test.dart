import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/shared/widgets/page_introduction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The title and the text under it (mini phase 1.15). Figma: the "Introduction"
// frame of Register and of Forgot password: Title/28 with a word in italic and
// cyan, 10 pixels of space, Body/14 in the soft color.

Future<void> _show(WidgetTester tester) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: const Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 350,
            child: PageIntroduction(
              title: 'Join the ',
              accent: 'room',
              copy: 'Create an account to vote on tracks.',
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  testWidgets('shows the whole title and the text', (tester) async {
    await _show(tester);

    expect(find.text('Join the room', findRichText: true), findsOneWidget);
    expect(find.text('Create an account to vote on tracks.'), findsOneWidget);
  });

  testWidgets('the text is 10 pixels under the title, both on the left', (
    tester,
  ) async {
    await _show(tester);

    final title = tester.getRect(
      find.text('Join the room', findRichText: true),
    );
    final copy = tester.getRect(
      find.text('Create an account to vote on tracks.'),
    );
    expect(title.left, 0);
    expect(copy.left, 0);
    // Title/28 has a line of 36 pixels, then 10 pixels of space.
    expect(title.height, closeTo(36, 0.01));
    expect(copy.top - title.bottom, closeTo(10, 0.01));
    expect(copy.height, closeTo(22, 0.01));
  });

  testWidgets('the last word is italic and cyan, the rest is not', (
    tester,
  ) async {
    await _show(tester);

    final rich = tester.widget<RichText>(
      find.byWidgetPredicate(
        (widget) =>
            widget is RichText && widget.text.toPlainText() == 'Join the room',
      ),
    );
    // `Text.rich` puts the span of the title inside a span of its own. So we go
    // down by hand: the span of the whole title (Title/28), then its two parts.
    final whole = (rich.text as TextSpan).children!.single as TextSpan;
    expect(whole.style!.fontSize, AppText.title28.fontSize);
    expect(whole.style!.fontStyle, FontStyle.normal);
    final parts = whole.children!.cast<TextSpan>();
    expect(parts.map((part) => part.text), ['Join the ', 'room']);
    // The first part has no style of its own: it has the one of the whole title.
    expect(parts.first.style, isNull);
    final accent = parts.last.style!;
    expect(accent.fontStyle, FontStyle.italic);
    expect(accent.color, AppColors.actionPrimary);
  });

  testWidgets('the text is soft, Body/14', (tester) async {
    await _show(tester);

    final style = tester
        .widget<Text>(find.text('Create an account to vote on tracks.'))
        .style!;
    expect(style.color, AppColors.textSoft);
    expect(style.fontSize, 14);
    expect(style.fontFamily, AppText.bodyFont);
  });

  testWidgets('without a text it is only the title (36 pixels high)', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 350,
              child: PageIntroduction(title: 'A fresh ', accent: 'start'),
            ),
          ),
        ),
      ),
    );

    expect(find.text('A fresh start', findRichText: true), findsOneWidget);
    // One text only: no space and no second line under the title.
    expect(find.byType(Text), findsOneWidget);
    expect(
      tester.getSize(find.byType(PageIntroduction)).height,
      closeTo(36, 0.01),
    );
  });
}

import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/name_line.dart';
import 'package:app/shared/widgets/profile_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/link_router.dart';
import '../../helpers/load_fonts.dart';

// A line of words with the name of a person as a link (mini phase 8.5).

void main() {
  setUpAll(loadAppFonts);

  group('NameLine', () {
    const soft = TextStyle(fontSize: 12, color: Color(0xFFBBC6CA));

    testWidgets('without an id it is the plain line that it was', (
      tester,
    ) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: NameLine(before: 'Hosted by ', name: 'Maya', style: soft),
        ),
      );

      final text = tester.widget<Text>(find.text('Hosted by Maya'));
      expect(text.style, soft);
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(find.byType(ProfileLink), findsNothing);
      await tester.tap(find.text('Hosted by Maya'));
      await tester.pumpAndSettle();
      expect(topLocation(router), '/');
    });

    testWidgets('an empty id is no id: the plain line', (tester) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: NameLine(
            before: 'Hosted by ',
            name: 'Maya',
            userId: '',
            style: soft,
          ),
        ),
      );

      expect(find.byType(ProfileLink), findsNothing);
      expect(tester.widget<Text>(find.text('Hosted by Maya')).textSpan, isNull);
    });

    testWidgets('with an id the name is cyan and a tap opens the profile', (
      tester,
    ) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: NameLine(
            before: 'Hosted by ',
            name: 'Maya',
            after: ' tonight',
            userId: 'u-maya',
            style: soft,
          ),
        ),
      );

      // The words are the same.
      expect(find.text('Hosted by Maya tonight'), findsOneWidget);
      final text = tester.widget<Text>(find.byType(Text));
      final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((s) => s.text), ['Hosted by ', 'Maya', ' tonight']);
      expect(spans[1].style!.color, AppColors.accentCyan);
      expect(spans[1].style!.fontWeight, FontWeight.w500);
      expect(spans[0].style, isNull);
      expect(spans[2].style, isNull);
      expect((text.textSpan! as TextSpan).style, soft);
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);

      await tester.tap(find.text('Hosted by Maya tonight'));
      await tester.pumpAndSettle();
      expect(topLocation(router), '/profile/u-maya');
    });

    testWidgets('only the words that are given are in the line', (
      tester,
    ) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: NameLine(name: 'Maya', userId: 'u-maya', style: soft),
        ),
      );

      final text = tester.widget<Text>(find.byType(Text));
      final spans = (text.textSpan! as TextSpan).children!.cast<TextSpan>();
      expect(spans.map((s) => s.text), ['Maya']);
    });

    testWidgets('a long name ends with … in one line', (tester) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: SizedBox(
            width: 100,
            child: NameLine(
              before: 'Hosted by ',
              name: 'A very very long name that does not fit',
              userId: 'u-maya',
              style: soft,
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(NameLine)).height, lessThan(20));
    });
  });
}

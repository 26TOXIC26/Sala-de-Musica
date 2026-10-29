import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/shared/widgets/profile_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/link_router.dart';
import '../../helpers/load_fonts.dart';

// The link to a profile (mini phase 8.4): a tap on a name or a picture opens the Profile tab for
// the user and the page `/profile/<id>` for anybody else.

void main() {
  setUpAll(loadAppFonts);

  group('a tap', () {
    testWidgets('on another person opens their page, and the arrow of that '
        'page comes back', (tester) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'u-bob', child: Text('Hosted by Bob')),
        ),
      );

      await tester.tap(find.text('Hosted by Bob'));
      await tester.pumpAndSettle();

      expect(topLocation(router), '/profile/u-bob');
      expect(find.text('Page of u-bob'), findsOneWidget);

      await tester.tap(find.text('back'));
      await tester.pumpAndSettle();
      expect(topLocation(router), '/');
      expect(find.text('Hosted by Bob'), findsOneWidget);
    });

    testWidgets('on the user opens the Profile tab (not a page of the user)', (
      tester,
    ) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'me-1', child: Text('Hosted by me')),
        ),
      );

      await tester.tap(find.text('Hosted by me'));
      await tester.pumpAndSettle();

      expect(topLocation(router), AppRoutes.profile);
      expect(find.text('The Profile tab'), findsOneWidget);
    });

    testWidgets('while the profile of the user is not there it opens the page '
        'of the id (that page sends the user to the Profile tab by itself)', (
      tester,
    ) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'me-1', child: Text('Hosted by me')),
        ),
        profile: FakeLoadingMe.new,
      );

      await tester.tap(find.text('Hosted by me'));
      await tester.pumpAndSettle();

      expect(topLocation(router), '/profile/me-1');
    });

    testWidgets('an id with a space or a slash is written safely in the '
        'address', (tester) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'a b/c', child: Text('Odd id')),
        ),
      );

      await tester.tap(find.text('Odd id'));
      await tester.pumpAndSettle();

      expect(topLocation(router), '/profile/a%20b%2Fc');
      expect(find.text('Page of a b/c'), findsOneWidget);
    });

    testWidgets('anywhere on the child counts, the empty space too', (
      tester,
    ) async {
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(
            userId: 'u-bob',
            child: SizedBox(width: 200, height: 40),
          ),
        ),
      );

      await tester.tapAt(tester.getCenter(find.byType(ProfileLink)));
      await tester.pumpAndSettle();

      expect(topLocation(router), '/profile/u-bob');
    });
  });

  group('no id', () {
    for (final id in [null, '']) {
      testWidgets('"$id" is only the child: nothing to tap', (tester) async {
        final router = await pumpWithRouter(
          tester,
          Center(
            child: ProfileLink(userId: id, child: const Text('Nobody')),
          ),
        );

        await tester.tap(find.text('Nobody'));
        await tester.pumpAndSettle();

        expect(topLocation(router), '/');
        final link = find.byType(ProfileLink);
        expect(
          find.descendant(of: link, matching: find.byType(GestureDetector)),
          findsNothing,
        );
        expect(
          find.descendant(of: link, matching: find.byType(MouseRegion)),
          findsNothing,
        );
      });
    }
  });

  group('for a screen reader and a mouse', () {
    testWidgets('the words of the child and a button that taps', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'u-bob', child: Text('Hosted by Bob')),
        ),
      );

      expect(
        tester.getSemantics(find.byType(ProfileLink)),
        matchesSemantics(
          label: 'Hosted by Bob',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('a child with no words gets the label', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(
            userId: 'u-bob',
            label: 'Profile of Bob',
            child: SizedBox(width: 32, height: 32),
          ),
        ),
      );

      expect(
        tester.getSemantics(find.byType(ProfileLink)),
        matchesSemantics(
          label: 'Profile of Bob',
          isButton: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });

    testWidgets('the mouse is a hand over it (in a browser)', (tester) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: ProfileLink(userId: 'u-bob', child: Text('Hosted by Bob')),
        ),
      );

      final region = tester.widget<MouseRegion>(
        find.descendant(
          of: find.byType(ProfileLink),
          matching: find.byType(MouseRegion),
        ),
      );
      expect(region.cursor, SystemMouseCursors.click);
    });
  });

  group('linkNameStyle', () {
    const base = TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: Colors.white,
      letterSpacing: 0.12,
    );

    test('is the cyan of the links, a little bolder, with the size of the '
        'line around it', () {
      final style = linkNameStyle(base);

      expect(style.color, AppColors.accentCyan);
      expect(style.fontWeight, FontWeight.w500);
      expect(style.fontSize, 12);
      expect(style.letterSpacing, 0.12);
    });

    test('a line with no weight gets Medium', () {
      expect(
        linkNameStyle(const TextStyle(fontSize: 12)).fontWeight,
        FontWeight.w500,
      );
    });

    test('a line that is Medium or heavier keeps its weight', () {
      for (final weight in [
        FontWeight.w500,
        FontWeight.w600,
        FontWeight.w700,
      ]) {
        expect(
          linkNameStyle(base.copyWith(fontWeight: weight)).fontWeight,
          weight,
        );
      }
    });
  });
}

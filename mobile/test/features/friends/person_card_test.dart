import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/person.dart';
import 'package:app/data/user_profile.dart';
import 'package:app/features/friends/person_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/premium_ring.dart';

// The card of a person in the tab Find people (mini phase 2.15). The numbers come from
// the Figma frame "Music Room — Find people" (`17:49097`): the card is 350 wide and
// starts at (20, 20) here.

const _bob = UserProfile(
  person: Person(id: 'u-bob', name: 'Bob Dylan'),
  publicBio: 'Rock, Indie and Jazz enthusiast',
  genres: ['Rock', 'Jazz', 'Blues'],
);

Widget _add() => SmallPillButton(
  label: 'Add friend',
  kind: SmallPillKind.outline,
  onPressed: () {},
);

Widget _sent() => const StatusPill(
  text: 'Request sent',
  background: AppColors.surfaceChip,
  color: AppColors.textSoft,
);

Future<void> _open(
  WidgetTester tester, {
  UserProfile profile = _bob,
  Widget? action,
  double width = 350,
  VoidCallback? onTap,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: width,
              child: PersonCard(
                profile: profile,
                action: action ?? _add(),
                onTap: onTap,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets('with a button (Add friend): 350 x 120', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(PersonCard)),
        const Rect.fromLTWH(20, 20, 350, 120),
      );
    });

    testWidgets('with a pill (Request sent): 350 x 114', (tester) async {
      await _open(tester, action: _sent());

      expect(tester.getSize(find.byType(PersonCard)), const Size(350, 114));
    });

    testWidgets('the card is the card color with corners of 12', (
      tester,
    ) async {
      await _open(tester);

      final box = tester.widget<DecoratedBox>(
        find
            .descendant(
              of: find.byType(PersonCard),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('the avatar is 44, 16 from the corner; the name starts 12 '
        'after it', (tester) async {
      await _open(tester);

      expect(
        tester.getRect(find.byType(AppAvatar)),
        const Rect.fromLTWH(36, 36, 44, 44),
      );
      expect(tester.getTopLeft(find.text('Bob Dylan')).dx, 92);
    });

    testWidgets('the name is Body/14 Semi Bold (22), the bio is Body/12 (18) '
        'in soft, 2 under the name', (tester) async {
      await _open(tester);

      final name = tester.getRect(find.text('Bob Dylan'));
      final bio = tester.getRect(find.text('Rock, Indie and Jazz enthusiast'));
      // (The two lines are 42 high in the middle of the avatar of 44.)
      expect(name.top, 37);
      expect(name.height, 22);
      expect(bio.top, 61);
      expect(bio.height, 18);
      final style = tester
          .widget<Text>(find.text('Rock, Indie and Jazz enthusiast'))
          .style!;
      expect(style.fontSize, 12);
      expect(style.color, AppColors.textSoft);
      expect(
        tester.widget<Text>(find.text('Bob Dylan')).style!.fontWeight,
        FontWeight.w600,
      );
    });

    testWidgets('a long name ends at the edge with "…" on one line', (
      tester,
    ) async {
      await _open(
        tester,
        profile: UserProfile(
          person: Person(id: 'u', name: List.filled(20, 'Longname').join(' ')),
        ),
      );

      final text = tester.widget<Text>(find.textContaining('Longname'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.getSize(find.byType(PersonCard)).height, 120);
    });

    testWidgets('a long bio ends at the edge with "…" on one line', (
      tester,
    ) async {
      await _open(
        tester,
        profile: UserProfile(
          person: _bob.person,
          publicBio: List.filled(30, 'very long').join(' '),
        ),
      );

      final text = tester.widget<Text>(find.textContaining('very long'));
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.getRect(find.byType(PersonCard)).height, 120);
    });

    testWidgets('no bio: only the name; the card keeps its height', (
      tester,
    ) async {
      await _open(
        tester,
        profile: const UserProfile(
          person: Person(id: 'u', name: 'Gus Hill'),
        ),
      );

      expect(find.text('Gus Hill'), findsOneWidget);
      expect(tester.getSize(find.byType(PersonCard)).height, 120);
      // The name alone is in the middle of the avatar (36 + (44 - 22) / 2).
      expect(tester.getRect(find.text('Gus Hill')).top, 47);
    });

    testWidgets('the 2 first genres are chips (26 high, 5 apart) under the '
        'person, 12 below it; the third is not shown', (tester) async {
      await _open(tester);

      expect(find.text('Rock'), findsOneWidget);
      expect(find.text('Jazz'), findsOneWidget);
      expect(find.text('Blues'), findsNothing);
      final first = tester.getRect(
        find.ancestor(of: find.text('Rock'), matching: find.byType(StatusPill)),
      );
      final second = tester.getRect(
        find.ancestor(of: find.text('Jazz'), matching: find.byType(StatusPill)),
      );
      expect(first.left, 36);
      // (The line is 32 high because of the button; the chip is in its middle.)
      expect(first.top, 95);
      expect(first.height, 26);
      expect(second.left, closeTo(first.right + 5, 0.01));
      expect(second.top, 95);
    });

    testWidgets('a genre chip: the chip color, the text soft', (tester) async {
      await _open(tester);

      final pill = tester.widget<StatusPill>(
        find.ancestor(of: find.text('Rock'), matching: find.byType(StatusPill)),
      );
      expect(pill.background, AppColors.surfaceChip);
      expect(pill.color, AppColors.textSoft);
    });

    testWidgets('one genre, and no genre at all', (tester) async {
      await _open(
        tester,
        profile: UserProfile(person: _bob.person, genres: const ['Funk']),
      );
      expect(find.text('Funk'), findsOneWidget);
      expect(find.byType(StatusPill), findsOneWidget);

      await _open(tester, profile: UserProfile(person: _bob.person));
      expect(find.byType(StatusPill), findsNothing);
      expect(find.byType(SmallPillButton), findsOneWidget);
    });

    testWidgets('the action is at the right (16 from the edge), as high as '
        'the genres line', (tester) async {
      await _open(tester);

      final button = tester.getRect(find.byType(SmallPillButton));
      expect(button.right, 354);
      expect(button.top, 92);
      expect(button.height, 32);

      await _open(tester, action: _sent());
      final pill = tester.getRect(
        find.ancestor(
          of: find.text('Request sent'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(pill.right, 354);
      expect(pill.top, 92);
    });

    testWidgets('with no genre the action stays at the right', (tester) async {
      await _open(tester, profile: UserProfile(person: _bob.person));

      expect(tester.getRect(find.byType(SmallPillButton)).right, 354);
    });

    testWidgets('long genres and a pill do not overflow: the genres are cut '
        'with "…"', (tester) async {
      await _open(
        tester,
        profile: UserProfile(
          person: _bob.person,
          genres: const [
            'Experimental Neo-Psychedelia Revival',
            'Japanese City Pop Fusion',
          ],
        ),
        action: _sent(),
      );

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PersonCard)).height, 114);
      // The pill stays at the right edge; the genres give way (they are cut).
      final pill = find.ancestor(
        of: find.text('Request sent'),
        matching: find.byType(StatusPill),
      );
      expect(tester.getRect(pill).right, 354);
      expect(tester.getRect(pill).left, greaterThan(190));
    });

    testWidgets('the picture of the person is the avatar', (tester) async {
      await _open(
        tester,
        profile: UserProfile(
          person: const Person(
            id: 'u',
            name: 'Dina',
            avatarUrl: 'https://example.com/dina.png',
          ),
        ),
      );

      final avatar = tester.widget<AppAvatar>(find.byType(AppAvatar));
      expect(avatar.image, isA<NetworkImage>());
    });
  });

  group('for a screen reader', () {
    testWidgets('the card says the name and the bio; the button stays its '
        'own button', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      expect(
        find.bySemanticsLabel('Bob Dylan, Rock, Indie and Jazz enthusiast'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Add friend'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('no bio: the card says only the name', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        profile: const UserProfile(
          person: Person(id: 'u', name: 'Gus Hill'),
        ),
      );

      expect(find.bySemanticsLabel('Gus Hill'), findsOneWidget);
      handle.dispose();
    });
  });

  group('a tap on the card (it opens the profile of the person)', () {
    testWidgets('calls onTap, not the action', (tester) async {
      var cardTaps = 0;
      await _open(tester, onTap: () => cardTaps++);

      await tester.tap(find.text('Bob Dylan'));
      await tester.pump();

      expect(cardTaps, 1);
    });

    testWidgets('the action keeps its own tap', (tester) async {
      var cardTaps = 0;
      var actionTaps = 0;
      await _open(
        tester,
        onTap: () => cardTaps++,
        action: SmallPillButton(
          label: 'Add friend',
          kind: SmallPillKind.outline,
          onPressed: () => actionTaps++,
        ),
      );

      await tester.tap(find.text('Add friend'));
      await tester.pump();

      expect(actionTaps, 1);
      expect(cardTaps, 0);
    });

    testWidgets('with onTap the card is a button for a screen reader, and the '
        'action stays its own stop', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, onTap: () {});

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Bob Dylan, Rock, Indie and Jazz enthusiast'),
        ),
        isSemantics(
          label: 'Bob Dylan, Rock, Indie and Jazz enthusiast',
          isButton: true,
          hasTapAction: true,
          hasFocusAction: true,
          isFocusable: true,
        ),
      );
      expect(find.bySemanticsLabel('Add friend'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('without onTap nothing happens and the card is not a button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester);

      await tester.tap(find.text('Bob Dylan'));
      await tester.pump();

      expect(
        tester.getSemantics(
          find.bySemanticsLabel('Bob Dylan, Rock, Indie and Jazz enthusiast'),
        ),
        isNot(isSemantics(isButton: true)),
      );
      handle.dispose();
    });
  });

  testWidgets(
    'the picture of a Premium person has the ring of the primary color (bonus VI.3)',
    (tester) async {
      await _open(
        tester,
        profile: const UserProfile(
          person: Person(id: 'u-bob', name: 'Bob Dylan', premium: true),
          publicBio: 'Rock',
        ),
      );

      expect(
        find.descendant(
          of: find.byType(PersonCard),
          matching: find.byType(PremiumRing),
        ),
        findsOneWidget,
      );
      // The picture is still 44 in the card.
      expect(tester.getSize(find.byType(AppAvatar)), const Size(44, 44));
    },
  );

  testWidgets('a Free person has no ring', (tester) async {
    await _open(tester);

    expect(find.byType(PremiumRing), findsNothing);
  });
}

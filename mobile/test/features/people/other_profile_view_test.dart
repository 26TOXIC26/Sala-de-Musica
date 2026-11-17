import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_theme.dart';
import 'package:app/data/person.dart';
import 'package:app/data/user_profile.dart';
import 'package:app/features/people/access_layer_card.dart';
import 'package:app/features/people/other_profile_view.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/premium_badge.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/load_fonts.dart';

// The page of another user, without the top bar and the calls (mini phase 2.16). The
// numbers come from the Figma frames "Music Room — Profile (someone else)"
// (`17:49214`) and "(friend)" (`17:49266`), 390 wide: the view starts at (20, 88)
// (64 for the top bar and 24 above).

const _bio =
    'Bass player & record collector. Finding the groove between soul, jazz and '
    'late-night electronics.';

const _stranger = UserProfile(
  person: Person(id: 'u-julian', name: 'Julian K.'),
  publicBio: _bio,
  genres: ['Soul', 'Jazz', 'House'],
);

const _friend = UserProfile(
  person: Person(id: 'u-julian', name: 'Julian K.'),
  publicBio: _bio,
  genres: ['Soul', 'Jazz', 'House'],
  friendsOnlyBio: 'Playing bass at weekend jams.',
);

Future<void> _open(
  WidgetTester tester,
  UserProfile profile, {
  Widget? action,
}) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 88, 20, 32),
          child: OtherProfileView(profile: profile, action: action),
        ),
      ),
    ),
  );
}

Widget get _bigButton => const SizedBox(width: double.infinity, height: 52);

Widget get _friendsPill => StatusPill.success(text: 'Friends');

Finder _card(String title) {
  return find.ancestor(
    of: find.text(title),
    matching: find.byType(AccessLayerCard),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('a stranger (Figma 17:49214)', () {
    testWidgets('the card of the person is 240 high with the big button: the '
        'ring of 104, the name, the button 318 x 52', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final persona = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_PersonaCard',
      );
      expect(tester.getRect(persona), const Rect.fromLTWH(20, 88, 350, 240));
      // The ring: 104, in the middle (195), 16 under the top of the card.
      final ring = tester.getRect(
        find
            .ancestor(
              of: find.byType(AppAvatar),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(ring, const Rect.fromLTWH(143, 104, 104, 104));
      expect(
        tester.getRect(find.byType(AppAvatar)),
        const Rect.fromLTWH(147, 108, 96, 96),
      );
    });

    testWidgets('the card of the person is the card color with corners of 12', (
      tester,
    ) async {
      await _open(tester, _stranger, action: _bigButton);

      final persona = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_PersonaCard',
      );
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: persona, matching: find.byType(DecoratedBox)).first,
      );
      final decoration = box.decoration as BoxDecoration;
      expect(decoration.color, AppColors.surfaceCard);
      expect(decoration.borderRadius, BorderRadius.circular(12));
    });

    testWidgets('the ring has the cyan tint, the name is Title/22 in the '
        'middle, 12 under the ring', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final ring = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(AppAvatar),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      final decoration = ring.decoration as BoxDecoration;
      expect(decoration.shape, BoxShape.circle);
      expect(decoration.color, AppColors.surfaceTealTint);
      final name = tester.getRect(find.text('Julian K.'));
      expect(name.top, 220);
      expect(name.height, 28);
      expect(name.center.dx, 195);
      final style = tester.widget<Text>(find.text('Julian K.')).style!;
      expect(style.fontSize, 22);
      expect(style.fontWeight, FontWeight.w600);
    });

    testWidgets('the action is 12 under the name and as wide as the card '
        'inside (318)', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final action = find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.height == 52,
      );
      expect(tester.getRect(action), const Rect.fromLTWH(36, 260, 318, 52));
    });

    testWidgets('the label and the title are 24 under the card; the title '
        'is 4 under the label', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final label = tester.getRect(find.text('PRIVACY ARCHITECTURE'));
      expect(label.top, 352);
      expect(label.height, 18);
      final style = tester
          .widget<Text>(find.text('PRIVACY ARCHITECTURE'))
          .style!;
      expect(style.color, AppColors.accentCyan);
      expect(style.fontSize, 12);
      final title = tester.getRect(find.text('Information access layers'));
      expect(title.top, 374);
      expect(title.height, 28);
    });

    testWidgets('Public information: 24 under the title, 350 x 218', (
      tester,
    ) async {
      await _open(tester, _stranger, action: _bigButton);

      expect(
        tester.getRect(_card('Public information')),
        const Rect.fromLTWH(20, 426, 350, 218),
      );
    });

    testWidgets('Public information: the pill Everyone is green with a '
        'globe', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final pill = tester.widget<StatusPill>(
        find.ancestor(
          of: find.text('Everyone'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(pill.background, AppColors.surfaceSuccessTint);
      expect(pill.color, AppColors.statusSuccess);
      expect(
        (pill.leading! as StatusPillIcon).asset,
        'assets/icons/globe_12.svg',
      );
    });

    testWidgets('Public information: the bio is Body/14 in the soft color, '
        'the genres are chips 8 apart', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final copy = tester.widget<Text>(find.text(_bio));
      expect(copy.style!.fontSize, 14);
      expect(copy.style!.color, AppColors.textSoft);
      expect(tester.getRect(find.text(_bio)).top, 520);
      final soul = tester.getRect(
        find.ancestor(of: find.text('Soul'), matching: find.byType(StatusPill)),
      );
      final jazz = tester.getRect(
        find.ancestor(of: find.text('Jazz'), matching: find.byType(StatusPill)),
      );
      final house = tester.getRect(
        find.ancestor(
          of: find.text('House'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(soul.top, 602);
      expect(soul.height, 26);
      expect(jazz.left, closeTo(soul.right + 8, 0.01));
      expect(house.left, closeTo(jazz.right + 8, 0.01));
      final pill = tester.widget<StatusPill>(
        find.ancestor(of: find.text('Soul'), matching: find.byType(StatusPill)),
      );
      expect(pill.background, AppColors.surfaceChip);
      expect(pill.color, AppColors.textSoft);
    });

    testWidgets('Friends-only circle: 24 under, 350 x 158, with the pill '
        '"Friends only" in cyan', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      expect(
        tester.getRect(_card('Friends-only circle')),
        const Rect.fromLTWH(20, 668, 350, 158),
      );
      final pill = tester.widget<StatusPill>(
        find.ancestor(
          of: find.text('Friends only'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(pill.background, AppColors.surfaceTealTint);
      expect(pill.color, AppColors.accentCyan);
      expect(
        (pill.leading! as StatusPillIcon).asset,
        'assets/icons/users_12.svg',
      );
    });

    testWidgets('the lock message: a lock of 24 in cyan, 12 before the text '
        '"Become friends to see this." (the row is 48 high)', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final text = find.text('Become friends to see this.');
      expect(tester.getRect(text).left, 72);
      // (The row starts at 762, with 12 above; the text of 22 is in the middle
      // of the lock of 24.)
      expect(tester.getRect(text).top, 775);
      expect(tester.widget<Text>(text).style!.color, AppColors.textSoft);
      final lock = find.byWidgetPredicate(
        (w) =>
            w is SvgPicture &&
            w.bytesLoader.toString().contains('lock_keyhole_24.svg'),
      );
      expect(tester.getRect(lock), const Rect.fromLTWH(36, 774, 24, 24));
      expect(
        tester.widget<SvgPicture>(lock).colorFilter,
        const ColorFilter.mode(AppColors.accentCyan, BlendMode.srcIn),
      );
    });

    testWidgets('the friends-only text is nowhere', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      expect(find.text('Playing bass at weekend jams.'), findsNothing);
    });
  });

  group('a friend (Figma 17:49266)', () {
    testWidgets('the card of the person is 214 high with the pill Friends '
        '(80 x 26) in the middle', (tester) async {
      await _open(tester, _friend, action: _friendsPill);

      final persona = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_PersonaCard',
      );
      expect(tester.getRect(persona), const Rect.fromLTWH(20, 88, 350, 214));
      final pill = tester.getRect(find.byType(StatusPill).first);
      expect(pill.center.dx, 195);
      expect(pill.top, 260);
      expect(pill.width, closeTo(80, 1.5));
    });

    testWidgets('the layers move up by 26: Public information at 400, '
        'Friends-only circle at 642, 132 high', (tester) async {
      await _open(tester, _friend, action: _friendsPill);

      expect(
        tester.getRect(_card('Public information')),
        const Rect.fromLTWH(20, 400, 350, 218),
      );
      expect(
        tester.getRect(_card('Friends-only circle')),
        const Rect.fromLTWH(20, 642, 350, 132),
      );
    });

    testWidgets('the friends-only text is Body/14 in the soft color, 16 under '
        'the title; no lock', (tester) async {
      await _open(tester, _friend, action: _friendsPill);

      final text = find.text('Playing bass at weekend jams.');
      expect(text, findsOneWidget);
      expect(tester.getRect(text).top, 736);
      expect(tester.widget<Text>(text).style!.color, AppColors.textSoft);
      expect(find.text('Become friends to see this.'), findsNothing);
    });
  });

  group('what the person did not write', () {
    testWidgets('no bio and no genres: two short muted sentences', (
      tester,
    ) async {
      await _open(
        tester,
        const UserProfile(
          person: Person(id: 'u', name: 'Gus Hill'),
        ),
      );

      final bio = find.text('No bio yet.');
      expect(bio, findsOneWidget);
      expect(tester.widget<Text>(bio).style!.color, AppColors.textMuted);
      final genres = find.text('No genres yet.');
      expect(genres, findsOneWidget);
      expect(tester.widget<Text>(genres).style!.color, AppColors.textMuted);
    });

    testWidgets('a friend who wrote nothing: "No friends-only text yet." (and '
        'no lock)', (tester) async {
      await _open(
        tester,
        const UserProfile(
          person: Person(id: 'u', name: 'Gus Hill'),
          friendsOnlyBio: '',
        ),
      );

      final text = find.text('No friends-only text yet.');
      expect(text, findsOneWidget);
      expect(tester.widget<Text>(text).style!.color, AppColors.textMuted);
      expect(find.text('Become friends to see this.'), findsNothing);
    });

    testWidgets('a bio of spaces only counts as no bio', (tester) async {
      await _open(
        tester,
        const UserProfile(
          person: Person(id: 'u', name: 'Gus Hill'),
          publicBio: '   ',
        ),
      );

      expect(find.text('No bio yet.'), findsOneWidget);
    });
  });

  group('the rest', () {
    testWidgets('no action: the card is the picture and the name only (16 + '
        '104 + 12 + 28 + 16 = 176)', (tester) async {
      await _open(tester, _stranger);

      final persona = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_PersonaCard',
      );
      expect(tester.getSize(persona).height, 176);
    });

    testWidgets('the picture of the person is the avatar', (tester) async {
      await _open(
        tester,
        const UserProfile(
          person: Person(
            id: 'u',
            name: 'Dina',
            avatarUrl: 'https://example.com/dina.png',
          ),
        ),
      );

      expect(
        tester.widget<AppAvatar>(find.byType(AppAvatar)).image,
        isA<NetworkImage>(),
      );
    });

    testWidgets('a long name uses 2 lines at the most and ends with "…"', (
      tester,
    ) async {
      await _open(
        tester,
        UserProfile(
          person: Person(id: 'u', name: List.filled(30, 'Longname').join(' ')),
        ),
      );

      final text = tester.widget<Text>(find.textContaining('Longname'));
      expect(text.maxLines, 2);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(tester.takeException(), isNull);
    });

    testWidgets('many genres go on a second line, 8 under the first', (
      tester,
    ) async {
      await _open(
        tester,
        UserProfile(
          person: const Person(id: 'u', name: 'X'),
          genres: [for (var i = 0; i < 12; i++) 'Genre number $i'],
        ),
      );

      final first = tester.getRect(
        find.ancestor(
          of: find.text('Genre number 0'),
          matching: find.byType(StatusPill),
        ),
      );
      final last = tester.getRect(
        find.ancestor(
          of: find.text('Genre number 11'),
          matching: find.byType(StatusPill),
        ),
      );
      expect(last.top, greaterThan(first.top));
      expect((last.top - first.top) % 34, 0);
      expect(tester.takeException(), isNull);
    });
  });

  group('a Premium account (bonus VI.3)', () {
    const premiumStranger = UserProfile(
      person: Person(id: 'u-julian', name: 'Julian K.'),
      publicBio: _bio,
      genres: ['Soul', 'Jazz', 'House'],
      premium: true,
    );
    const premiumFriend = UserProfile(
      person: Person(id: 'u-julian', name: 'Julian K.'),
      publicBio: _bio,
      genres: ['Soul', 'Jazz', 'House'],
      friendsOnlyBio: 'Playing bass at weekend jams.',
      premium: true,
    );

    testWidgets(
      'has the ring of the primary color around the picture, and the badge under the name',
      (tester) async {
        await _open(
          tester,
          premiumStranger,
          action: const SizedBox(
            key: Key('action'),
            width: double.infinity,
            height: 52,
          ),
        );

        expect(find.byType(PremiumRing), findsOneWidget);
        expect(find.text('Premium account'), findsOneWidget);
        final ring = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(PremiumRing),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        expect(
          (ring.decoration as BoxDecoration).color,
          AppColors.actionPrimary,
        );
        // Under the name, above the big button.
        final name = tester.getRect(find.text('Julian K.'));
        final badge = tester.getRect(find.byType(PremiumBadge));
        expect(badge.top, greaterThanOrEqualTo(name.bottom));
        expect(
          badge.bottom,
          lessThanOrEqualTo(
            tester.getRect(find.byKey(const Key('action'))).top,
          ),
        );
        expect(badge.center.dx, closeTo(195, 0.5));
      },
    );

    testWidgets(
      'keeps the same place for the picture: the ring is 104, the picture 96',
      (tester) async {
        await _open(tester, premiumStranger, action: _bigButton);

        expect(
          tester.getRect(find.byType(PremiumRing)),
          const Rect.fromLTWH(143, 104, 104, 104),
        );
        expect(
          tester.getRect(find.byType(AppAvatar)),
          const Rect.fromLTWH(147, 108, 96, 96),
        );
      },
    );

    testWidgets(
      'a friend who is Premium has the mark and the friends-only text',
      (tester) async {
        await _open(tester, premiumFriend, action: _friendsPill);

        expect(find.byType(PremiumRing), findsOneWidget);
        expect(find.text('Premium account'), findsOneWidget);
        expect(find.text('Playing bass at weekend jams.'), findsOneWidget);
      },
    );

    testWidgets('a Free account has no ring and no badge', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      expect(find.byType(PremiumRing), findsNothing);
      expect(find.byType(PremiumBadge), findsNothing);
      expect(find.text('Premium account'), findsNothing);
    });

    testWidgets('the Free ring is the cyan tint it always was', (tester) async {
      await _open(tester, _stranger, action: _bigButton);

      final ring = tester.widget<DecoratedBox>(
        find
            .ancestor(
              of: find.byType(AppAvatar),
              matching: find.byType(DecoratedBox),
            )
            .first,
      );
      expect(
        (ring.decoration as BoxDecoration).color,
        AppColors.surfaceTealTint,
      );
    });
  });
}

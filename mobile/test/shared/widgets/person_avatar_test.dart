import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/person_avatar.dart';
import 'package:app/shared/widgets/profile_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/link_router.dart';
import '../../helpers/load_fonts.dart';

import 'package:app/shared/widgets/premium_ring.dart';

// The round picture of a person that opens their profile (mini phase 8.5).

void main() {
  setUpAll(loadAppFonts);

  group('PersonAvatar', () {
    testWidgets('without an id it is only the picture', (tester) async {
      await pumpWithRouter(
        tester,
        const Center(child: PersonAvatar(name: 'Maya', size: 24)),
      );

      expect(find.byType(AppAvatar), findsOneWidget);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(24, 24));
      expect(find.byType(ProfileLink), findsNothing);
    });

    testWidgets('an empty id is no id: only the picture', (tester) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: PersonAvatar(name: 'Maya', size: 24, userId: ''),
        ),
      );

      expect(find.byType(ProfileLink), findsNothing);
      expect(find.byType(AppAvatar), findsOneWidget);
    });

    testWidgets('with an id a tap opens the profile, and a screen reader '
        'hears Profile of the name', (tester) async {
      final handle = tester.ensureSemantics();
      final router = await pumpWithRouter(
        tester,
        const Center(
          child: PersonAvatar(name: 'Maya', size: 24, userId: 'u-maya'),
        ),
      );

      expect(tester.getSize(find.byType(AppAvatar)), const Size(24, 24));
      expect(
        tester.getSemantics(find.byType(ProfileLink)),
        matchesSemantics(
          label: 'Profile of Maya',
          isButton: true,
          hasTapAction: true,
        ),
      );
      await tester.tap(find.byType(AppAvatar));
      await tester.pumpAndSettle();
      expect(topLocation(router), '/profile/u-maya');
      handle.dispose();
    });

    testWidgets('passes the picture on', (tester) async {
      const image = NetworkImage('https://example.com/maya.png');
      await pumpWithRouter(
        tester,
        const Center(
          child: PersonAvatar(
            name: 'Maya',
            size: 24,
            image: image,
            userId: 'u-maya',
          ),
        ),
      );

      expect(tester.widget<AppAvatar>(find.byType(AppAvatar)).image, image);
    });
  });

  group('a Premium account (bonus VI.3)', () {
    testWidgets('has the ring around the picture, with or without an id', (
      tester,
    ) async {
      await pumpWithRouter(
        tester,
        const Center(
          child: PersonAvatar(
            name: 'Maya',
            size: 40,
            userId: 'u-maya',
            premium: true,
          ),
        ),
      );
      expect(find.byType(PremiumRing), findsOneWidget);
      expect(find.byType(ProfileLink), findsOneWidget);

      await pumpWithRouter(
        tester,
        const Center(
          child: PersonAvatar(name: 'Maya', size: 40, premium: true),
        ),
      );
      expect(find.byType(PremiumRing), findsOneWidget);
      expect(find.byType(ProfileLink), findsNothing);
    });

    testWidgets('a Free account has none, and the size does not change', (
      tester,
    ) async {
      await pumpWithRouter(
        tester,
        const Center(child: PersonAvatar(name: 'Maya', size: 40)),
      );

      expect(find.byType(PremiumRing), findsNothing);
      expect(tester.getSize(find.byType(AppAvatar)), const Size(40, 40));
    });
  });
}

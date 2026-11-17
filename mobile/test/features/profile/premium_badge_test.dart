import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/data/plan.dart';
import 'package:app/features/profile/my_avatar.dart';
import 'package:app/features/profile/profile_avatar.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/premium_badge.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The mark of a Premium account (bonus VI.3, free vs paid): the badge *Premium account* under the name
// and a ring of the primary color around the picture, on the Profile tab and in the header of every
// tab. A Free account has neither, and a backend that says nothing about the offer gives the card as
// it was.

const _badgeText = 'Premium account';

Future<void> _openProfile(WidgetTester tester, {String? plan}) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (plan != null) backend.profile = {...backend.profile, 'plan': plan};
  await pumpApp(tester, location: AppRoutes.profile, adapter: backend.adapter);
}

/// The decoration of the ring of the primary color of a Premium account.
BoxDecoration _ringOf(WidgetTester tester, Finder ring) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(of: ring, matching: find.byType(DecoratedBox)).first,
  );
  return box.decoration as BoxDecoration;
}

void main() {
  setUpAll(loadAppFonts);

  group('the badge', () {
    testWidgets(
      'is a pill filled with the primary color, with dark words and the sparkles',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(body: Center(child: PremiumBadge())),
          ),
        );

        expect(find.text(_badgeText), findsOneWidget);
        final pill = tester.widget<StatusPill>(find.byType(StatusPill));
        expect(pill.background, AppColors.actionPrimary);
        expect(pill.color, AppColors.textOnPrimary);
        expect(pill.leading, isA<StatusPillIcon>());
        // Dark words on the primary color, like the big buttons: easy to read (4.5 to 1 at least).
        final text = tester.widget<Text>(find.text(_badgeText));
        expect(text.style!.color, AppColors.textOnPrimary);
      },
    );
  });

  group('the ring', () {
    testWidgets(
      'is the primary color, round, outside the picture, with a halo',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: Center(
                child: PremiumRing(width: 4, child: AppAvatar(size: 88)),
              ),
            ),
          ),
        );

        // The ring is 4 on each side of the picture of 88.
        expect(tester.getSize(find.byType(PremiumRing)), const Size(96, 96));
        final decoration = _ringOf(tester, find.byType(PremiumRing));
        expect(decoration.shape, BoxShape.circle);
        expect(decoration.color, AppColors.actionPrimary);
        expect(decoration.boxShadow, isNotEmpty);
        expect(decoration.boxShadow!.single.color.a, greaterThan(0.4));
      },
    );

    testWidgets('goes without the halo when it is asked to', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Center(
              child: PremiumRing(
                width: 2,
                glow: false,
                child: AppAvatar(size: 30),
              ),
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(PremiumRing)), const Size(34, 34));
      expect(_ringOf(tester, find.byType(PremiumRing)).boxShadow, isNull);
    });
  });

  group('the persona card', () {
    Future<void> pumpCard(WidgetTester tester, {required bool premium}) {
      return tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 350,
                child: ProfilePersonaCard(name: 'Maya Lin', premium: premium),
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('says Premium account under the name of a Premium user', (
      tester,
    ) async {
      await pumpCard(tester, premium: true);

      expect(find.text(_badgeText), findsOneWidget);
      // Under the name, above the button.
      final name = tester.getRect(find.text('Maya Lin'));
      final label = tester.getRect(find.text(_badgeText));
      final button = tester.getRect(find.text('Edit Profile'));
      expect(label.top, greaterThanOrEqualTo(name.bottom));
      expect(label.bottom, lessThanOrEqualTo(button.top));
      // The pill is in the middle (its text is a little to the right of it: the icon is on its left).
      expect(
        tester.getCenter(find.byType(StatusPill)).dx,
        closeTo(tester.getCenter(find.text('Maya Lin')).dx, 0.5),
      );
    });

    testWidgets(
      'puts the ring of the primary color on the picture of a Premium user',
      (tester) async {
        await pumpCard(tester, premium: true);

        expect(find.byType(PremiumRing), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ProfileAvatar),
            matching: find.byType(PremiumRing),
          ),
          findsOneWidget,
        );
        expect(tester.getSize(find.byType(ProfileAvatar)), const Size(96, 96));
      },
    );

    testWidgets(
      'says nothing and has no ring for a Free user, and the card is as high as it was',
      (tester) async {
        await pumpCard(tester, premium: false);
        final free = tester.getSize(find.byType(ProfilePersonaCard)).height;
        expect(find.text(_badgeText), findsNothing);
        expect(find.byType(PremiumRing), findsNothing);
        expect(find.byType(PremiumBadge), findsNothing);

        await pumpCard(tester, premium: true);
        final premium = tester.getSize(find.byType(ProfilePersonaCard)).height;

        expect(premium, greaterThan(free));
      },
    );
  });

  group('the Profile page', () {
    testWidgets('a Premium user has the badge and the ring', (tester) async {
      await _openProfile(tester, plan: 'PREMIUM');

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text(_badgeText), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(ProfileAvatar),
          matching: find.byType(PremiumRing),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a Free user has neither', (tester) async {
      await _openProfile(tester, plan: 'FREE');

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text(_badgeText), findsNothing);
      expect(find.byType(PremiumRing), findsNothing);
    });

    testWidgets('a backend that says nothing about the offer has neither', (
      tester,
    ) async {
      await _openProfile(tester);

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text(_badgeText), findsNothing);
      expect(find.byType(PremiumRing), findsNothing);
    });

    testWidgets(
      'the badge and the ring follow the offer: Free has none, Premium has both, Free again has none',
      (tester) async {
        await _openProfile(tester, plan: 'FREE');
        expect(find.byType(PremiumRing), findsNothing);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ProfilePage)),
        );

        // The call runs while the test pumps (it is not awaited: its timers are in fake time).
        unawaited(
          container.read(myProfileProvider.notifier).switchPlan(Plan.premium),
        );
        await tester.pumpAndSettle();

        expect(find.text(_badgeText), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ProfileAvatar),
            matching: find.byType(PremiumRing),
          ),
          findsOneWidget,
        );

        unawaited(
          container.read(myProfileProvider.notifier).switchPlan(Plan.free),
        );
        await tester.pumpAndSettle();

        expect(find.text(_badgeText), findsNothing);
        expect(find.byType(PremiumRing), findsNothing);
      },
    );
  });

  group('the header of the tabs', () {
    Future<void> openEvents(WidgetTester tester, {String? plan}) async {
      tester.view.physicalSize = const Size(390, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = FakeAuthBackend()
        ..validAccess = fakeLogin.accessToken
        ..validRefresh = fakeLogin.refreshToken;
      if (plan != null) backend.profile = {...backend.profile, 'plan': plan};
      await pumpApp(
        tester,
        location: AppRoutes.events,
        adapter: backend.adapter,
        settleTime: const Duration(milliseconds: 100),
      );
    }

    testWidgets(
      'the small picture of a Premium user has the ring of the primary color',
      (tester) async {
        await openEvents(tester, plan: 'PREMIUM');

        final ring = find.descendant(
          of: find.byType(MyAvatar),
          matching: find.byType(PremiumRing),
        );
        expect(ring, findsOneWidget);
        // The ring is inside the 36 of the button (34 inside its thin line), the picture is 30, and no halo
        // (it would fall on the buttons next to it).
        expect(tester.getSize(ring), const Size(34, 34));
        expect(
          tester.getSize(
            find.descendant(
              of: find.byType(MyAvatar),
              matching: find.byType(AppAvatar),
            ),
          ),
          const Size(30, 30),
        );
        expect(_ringOf(tester, ring).color, AppColors.actionPrimary);
        expect(_ringOf(tester, ring).boxShadow, isNull);
      },
    );

    testWidgets('the small picture of a Free user is as it was: 34, no ring', (
      tester,
    ) async {
      await openEvents(tester, plan: 'FREE');

      expect(
        find.descendant(
          of: find.byType(MyAvatar),
          matching: find.byType(PremiumRing),
        ),
        findsNothing,
      );
      expect(
        tester.getSize(
          find.descendant(
            of: find.byType(MyAvatar),
            matching: find.byType(AppAvatar),
          ),
        ),
        const Size(34, 34),
      );
    });

    testWidgets('the button still says My profile to a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await openEvents(tester, plan: 'PREMIUM');

      expect(find.bySemanticsLabel('My profile'), findsOneWidget);
      handle.dispose();
    });
  });
}

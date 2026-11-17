import 'package:app/app/router/app_routes.dart';
import 'package:app/features/settings/security_card.dart';
import 'package:app/features/settings/subscription_card.dart';
import 'package:app/features/settings/device_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The *Subscription* card of Settings (bonus VI.3, free vs paid): the two offers, the one that the user is
// on, and the button that switches to the other. There is no payment.

/// Opens Settings on a tall window. [plan] is the offer of the user (`null`: the backend says nothing).
Future<FakeAuthBackend> _open(
  WidgetTester tester, {
  String? plan,
  FakeAuthBackend? backend,
}) async {
  tester.view.physicalSize = const Size(390, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  if (plan != null) fake.profile = {...fake.profile, 'plan': plan};
  await pumpApp(
    tester,
    location: AppRoutes.settings,
    // Settings is open to a user who is signed out: this one has a login (the profile is theirs).
    signedIn: true,
    adapter: fake.adapter,
    settleTime: const Duration(milliseconds: 100),
  );
  return fake;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pumpAndSettle();
}

Finder get _card => find.byType(SubscriptionCard);

void main() {
  setUpAll(loadAppFonts);

  group('a user on the Free offer', () {
    testWidgets(
      'sees the two offers, which one is current, and the way to Premium',
      (tester) async {
        await _open(tester, plan: 'FREE');

        expect(find.text('Subscription'), findsOneWidget);
        expect(find.text('Free'), findsOneWidget);
        expect(find.text('Premium'), findsOneWidget);
        expect(find.text('Switch to Premium'), findsOneWidget);
        expect(find.text('Switch to Free'), findsNothing);
        expect(
          find.text('No payment: this is a demo of the two offers.'),
          findsOneWidget,
        );
        // What each offer gives.
        expect(
          find.textContaining('Listen, vote and make playlists'),
          findsOneWidget,
        );
        expect(find.textContaining('choose who can edit'), findsOneWidget);
        // *Current* is on the row of Free (above Premium).
        expect(find.text('Current'), findsOneWidget);
        expect(
          tester.getCenter(find.text('Current')).dy,
          lessThan(tester.getCenter(find.text('Premium')).dy),
        );
      },
    );

    testWidgets('switches to Premium, and the card follows at once', (
      tester,
    ) async {
      final backend = await _open(tester, plan: 'FREE');

      await _tap(tester, find.text('Switch to Premium'));

      expect(backend.planCalls, ['PREMIUM']);
      expect(backend.profile['plan'], 'PREMIUM');
      expect(find.text('Switch to Free'), findsOneWidget);
      expect(find.text('Switch to Premium'), findsNothing);
      // *Current* moved to the row of Premium (under Free).
      expect(find.text('Current'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Current')).dy,
        greaterThan(tester.getCenter(find.text('Free')).dy),
      );
      expect(
        find.textContaining('Back to Free keeps your playlists and editors'),
        findsOneWidget,
      );
    });

    testWidgets('a switch that fails says why, and the button works again', (
      tester,
    ) async {
      final backend = await _open(tester, plan: 'FREE');
      backend.planAnswer = (options) async =>
          jsonAnswer('{"detail": "boom"}', 500);

      await _tap(tester, find.text('Switch to Premium'));

      expect(backend.planCalls, ['PREMIUM']);
      expect(
        tester
            .widget<AppBanner>(
              find.descendant(of: _card, matching: find.byType(AppBanner)),
            )
            .kind,
        AppBannerKind.error,
      );
      // Still Free, and the button is there for another try.
      expect(find.text('Switch to Premium'), findsOneWidget);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton).last).onPressed,
        isNotNull,
      );

      backend.planAnswer = null;
      await _tap(tester, find.text('Switch to Premium'));

      expect(find.text('Switch to Free'), findsOneWidget);
      expect(
        find.descendant(of: _card, matching: find.byType(AppBanner)),
        findsNothing,
      );
    });
  });

  group('a user on the Premium offer', () {
    testWidgets('sees Premium as the current offer and the way back to Free', (
      tester,
    ) async {
      await _open(tester, plan: 'PREMIUM');

      expect(find.text('Switch to Free'), findsOneWidget);
      expect(find.text('Switch to Premium'), findsNothing);
      expect(
        find.textContaining('Back to Free keeps your playlists and editors'),
        findsOneWidget,
      );
      expect(find.text('Current'), findsOneWidget);
      expect(
        tester.getCenter(find.text('Current')).dy,
        greaterThan(tester.getCenter(find.text('Free')).dy),
      );
    });

    testWidgets(
      'goes back to Free, and nothing is asked to be paid or confirmed',
      (tester) async {
        final backend = await _open(tester, plan: 'PREMIUM');

        await _tap(tester, find.text('Switch to Free'));

        expect(backend.planCalls, ['FREE']);
        expect(find.text('Switch to Premium'), findsOneWidget);
        expect(find.text('Switch to Free'), findsNothing);
      },
    );
  });

  group('when the offer is not known', () {
    testWidgets('a backend that says no plan: no card, and no empty space', (
      tester,
    ) async {
      // The default profile of the fake has no `plan`: the page is as it was before the offers.
      await _open(tester);

      expect(_card, findsOneWidget);
      expect(find.text('Subscription'), findsNothing);
      expect(tester.getSize(_card).height, 0);
      // The cards are 16 apart as in Figma.
      final security = tester.getRect(find.byType(SecurityCard));
      final device = tester.getRect(find.byType(ThisDeviceCard));
      expect(device.top - security.bottom, 16);
    });

    testWidgets('a server that does not answer: no card either', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      // `pumpApp` gives a server that is off after the check of the login.
      await pumpApp(tester, location: AppRoutes.settings, signedIn: true);

      expect(find.text('Subscription'), findsNothing);
      expect(tester.getSize(_card).height, 0);
    });
  });

  testWidgets(
    'the card is between Security and This device, 16 pixels from each',
    (tester) async {
      await _open(tester, plan: 'FREE');

      final security = tester.getRect(find.byType(SecurityCard));
      final card = tester.getRect(_card);
      final device = tester.getRect(find.byType(ThisDeviceCard));

      expect(card.left, 20);
      expect(card.width, 350);
      // (The widget holds the 16 under the card, so it is 16 higher than the card.)
      expect(card.top - security.bottom, 16);
      expect(device.top - card.bottom, 0);
      expect(find.byType(SecondaryButton).last, findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    },
  );
}

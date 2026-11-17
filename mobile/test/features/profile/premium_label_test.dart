import 'package:app/app/router/app_routes.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The label *Premium Member* that Figma draws under the name (bonus VI.3, free vs paid): a user on the
// Premium offer has it, a Free user has not, and a backend that says nothing about the offer gives
// the card as it was.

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

void main() {
  setUpAll(loadAppFonts);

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

    testWidgets('says Premium Member under the name of a Premium user', (
      tester,
    ) async {
      await pumpCard(tester, premium: true);

      expect(find.text('Premium Member'), findsOneWidget);
      // Under the name, above the button.
      final name = tester.getRect(find.text('Maya Lin'));
      final label = tester.getRect(find.text('Premium Member'));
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
      'says nothing for a Free user, and the card is as high as it was',
      (tester) async {
        await pumpCard(tester, premium: false);
        final free = tester.getSize(find.byType(ProfilePersonaCard)).height;
        expect(find.text('Premium Member'), findsNothing);

        await pumpCard(tester, premium: true);
        final premium = tester.getSize(find.byType(ProfilePersonaCard)).height;

        expect(premium, greaterThan(free));
      },
    );
  });

  group('the Profile page', () {
    testWidgets('a Premium user has the label', (tester) async {
      await _openProfile(tester, plan: 'PREMIUM');

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Premium Member'), findsOneWidget);
    });

    testWidgets('a Free user has none', (tester) async {
      await _openProfile(tester, plan: 'FREE');

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Premium Member'), findsNothing);
    });

    testWidgets('a backend that says nothing about the offer has none', (
      tester,
    ) async {
      await _openProfile(tester);

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.text('Premium Member'), findsNothing);
    });
  });
}

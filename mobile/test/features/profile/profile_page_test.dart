import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/app/theme/app_text.dart';
import 'package:app/features/friends/friends_page.dart';
import 'package:app/features/profile/edit_profile_page.dart';
import 'package:app/features/profile/friends_only_card.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_avatar.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/features/profile/public_information_card.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/list_states.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The places of the Profile page (mini phases 2.6 and 2.7). The numbers come from
// the Figma frame "Music Room — Listener Profile" (`1:1569`), 390 wide. The page
// of Figma has things that the app does not draw because the backend has nothing
// for them (the handle, *Premium Member*, the numbers, Share...). The data comes
// from a fake backend (`sampleProfile`); what the page does while it loads, when
// it fails, and with other data is in `profile_live_test.dart`.

/// A window of the size of the Figma frame, but tall enough for the whole top
/// part.
Future<FakeAuthBackend> _openProfile(
  WidgetTester tester, {
  Size size = const Size(390, 1000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  // The backend knows the login of the tests, and gives the sample profile.
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  await pumpApp(tester, location: AppRoutes.profile, adapter: backend.adapter);
  return backend;
}

/// A text of the sample profile.
String _sample(String key) => sampleProfile()[key]! as String;

void main() {
  setUpAll(loadAppFonts);

  group('the places', () {
    testWidgets(
      'the header is 64 high at the top, with the photo on the right',
      (tester) async {
        await _openProfile(tester);

        expect(
          tester.getRect(find.byType(AppHeader)),
          const Rect.fromLTWH(0, 0, 390, 64),
        );
        expect(find.text('Profile'), findsWidgets);
        final subtitle = tester.getRect(
          find.descendant(
            of: find.byType(AppHeader),
            matching: find.text('Profile'),
          ),
        );
        expect(subtitle.topLeft, const Offset(20, 36));
        expect(subtitle.height, 16);
        final photo = tester.widget<AppAvatar>(
          find.descendant(
            of: find.byType(AppHeader),
            matching: find.byType(AppAvatar),
          ),
        );
        expect(photo.size, 32);
        // The sample user has no address of a picture.
        expect(photo.image, isNull);
        expect(
          tester.getRect(
            find.descendant(
              of: find.byType(AppHeader),
              matching: find.byType(AppAvatar),
            ),
          ),
          const Rect.fromLTWH(338, 16, 32, 32),
        );
      },
    );

    testWidgets('the gear is a round button of 40, at the right of a row of '
        '44 under the header (also on a phone, where Material wants 48)', (
      tester,
    ) async {
      // The tests run as an Android phone by default.
      expect(defaultTargetPlatform, TargetPlatform.android);
      await _openProfile(tester);

      // 64 + 4 above the button.
      expect(
        tester.getRect(find.byType(IconButton)),
        const Rect.fromLTWH(330, 68, 40, 40),
      );
    });

    testWidgets('the card of the person starts at y 124, 20 from the sides', (
      tester,
    ) async {
      await _openProfile(tester);

      // 64 + the row of 44 + 16.
      expect(
        tester.getRect(find.byType(ProfilePersonaCard)),
        const Rect.fromLTWH(20, 124, 350, 222),
      );
      expect(
        tester.getRect(find.byType(ProfileAvatar)),
        const Rect.fromLTWH(147, 140, 96, 96),
      );
      expect(
        tester.getRect(find.text('Maya Lin')),
        const Rect.fromLTWH(36, 244, 318, 30),
      );
    });

    testWidgets('the title of the layers is 16 under the card', (tester) async {
      await _openProfile(tester);

      // 346 + 16 + 4 above the small label.
      expect(
        tester.getTopLeft(find.text('PRIVACY ARCHITECTURE')),
        const Offset(20, 366),
      );
      expect(
        tester.getTopLeft(find.text('Information Access Layers')),
        const Offset(20, 382),
      );
    });

    testWidgets(
      'the title of the layers: a small cyan label and a title of 18',
      (tester) async {
        await _openProfile(tester);

        // Figma: Label/12/Medium — 16 tracking 0.6, in cyan.
        final label = tester
            .widget<Text>(find.text('PRIVACY ARCHITECTURE'))
            .style!;
        expect(label.fontSize, 12);
        expect(label.fontWeight, FontWeight.w500);
        expect(label.height, closeTo(16 / 12, 0.001));
        expect(label.letterSpacing, 0.6);
        expect(label.color, AppColors.accentCyan);
        // Figma: Plus Jakarta Sans SemiBold 18 — 24, tracking -0.09.
        final title = tester
            .widget<Text>(find.text('Information Access Layers'))
            .style!;
        expect(title.fontFamily, AppText.titleFont);
        expect(title.fontSize, 18);
        expect(title.fontWeight, FontWeight.w600);
        expect(title.height, closeTo(24 / 18, 0.001));
        expect(title.letterSpacing, -0.09);
        expect(title.color, AppColors.textPrimary);
      },
    );

    testWidgets('every part uses the 350 pixels between the 20 of the sides', (
      tester,
    ) async {
      await _openProfile(tester);

      final titleBlock = find
          .ancestor(
            of: find.text('PRIVACY ARCHITECTURE'),
            matching: find.byType(Padding),
          )
          .first;
      expect(tester.getSize(titleBlock).width, 350);
      expect(tester.getRect(titleBlock).left, 20);
      expect(tester.getSize(find.byType(ProfilePersonaCard)).width, 350);
      expect(tester.getSize(find.byType(PublicInformationCard)).width, 350);
    });

    testWidgets('the public card is 16 under the title, with the 3 parts', (
      tester,
    ) async {
      await _openProfile(tester);

      // 382 + 24 + 16.
      final card = tester.getRect(find.byType(PublicInformationCard));
      expect(card.left, 20);
      expect(card.top, 422);
      expect(card.width, 350);
      // Figma: 307.75 with the row of numbers (6.4).
      expect(card.height, closeTo(307.75, 0.01));
      expect(find.text('Public Information'), findsOneWidget);
      expect(find.text(_sample('public_bio')), findsOneWidget);
      expect(find.text('Signature Genre Palette'), findsOneWidget);
    });
  });

  group('the two other layers (2.7)', () {
    testWidgets('the friends-only card is 16 under the public card, and the '
        'private card 16 under it, all 350 wide', (tester) async {
      await _openProfile(tester, size: const Size(390, 1400));

      final public = tester.getRect(find.byType(PublicInformationCard));
      final friends = tester.getRect(find.byType(FriendsOnlyCard));
      final private = tester.getRect(find.byType(PrivateVaultCard));
      expect(friends.left, 20);
      expect(friends.width, 350);
      expect(friends.top, public.bottom + 16);
      expect(private.left, 20);
      expect(private.width, 350);
      expect(private.top, friends.bottom + 16);
      // The public card ends at 422 + 307.75.
      expect(friends.top, closeTo(745.75, 0.01));
    });

    testWidgets('they show the sample text of each layer, and the masked '
        'email', (tester) async {
      await _openProfile(tester, size: const Size(390, 1400));

      expect(find.text(_sample('friends_only_bio')), findsOneWidget);
      expect(find.text(_sample('private_notes')), findsOneWidget);
      expect(find.text('m***@studio.cc'), findsOneWidget);
      expect(find.text('Friends-Only Circle'), findsOneWidget);
      expect(find.text('Private Vault'), findsOneWidget);
    });

    testWidgets('the parts of Figma that the backend has no data for are not '
        'drawn: the rooms, the radar and the list of the devices', (
      tester,
    ) async {
      await _openProfile(tester, size: const Size(390, 1400));

      for (final hidden in const [
        'Recent Listening Rooms Attended',
        'Nearby Proximity Radar',
        'Connected Sound Systems',
        'Master Handoff',
        'Queue Democracy',
      ]) {
        expect(find.textContaining(hidden), findsNothing, reason: hidden);
      }
      // Since 7.3 the devices page exists: its link is in the Private Vault card.
      expect(find.text('Manage Delegated Control'), findsOneWidget);
    });
  });

  group('what it shows', () {
    testWidgets('the sample of Figma (until the page is live, in 2.8)', (
      tester,
    ) async {
      await _openProfile(tester);

      expect(find.text('Maya Lin'), findsOneWidget);
      for (final genre
          in sampleProfile()['music_preferences']! as List<Object?>) {
        expect(find.text(genre! as String), findsOneWidget);
      }
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Privacy Controls'), findsOneWidget);
    });

    testWidgets('not what the backend has no data for', (tester) async {
      await _openProfile(tester);

      for (final hidden in const [
        'Premium Member',
        'Followers',
        'Brooklyn Node Active',
        '@mayalin',
      ]) {
        expect(find.textContaining(hidden), findsNothing, reason: hidden);
      }
      expect(find.textContaining('Joined'), findsNothing);
      // No Share button and no cast button: the gear is the only button of the
      // top (the other buttons are the two of the card and the bottom bar).
      expect(find.byTooltip('Share'), findsNothing);
      expect(find.byType(IconButton), findsOneWidget);
    });
  });

  group('the buttons', () {
    testWidgets('the row Friends of the Friends-Only card opens the Friends '
        'page, and its arrow comes back here', (tester) async {
      await _openProfile(tester, size: const Size(390, 1200));

      // The row of the card (the row of numbers says Friends too).
      await tester.tap(
        find.descendant(
          of: find.byType(FriendsOnlyCard),
          matching: find.text('Friends'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FriendsPage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('the gear opens Settings, and Settings comes back here', (
      tester,
    ) async {
      await _openProfile(tester);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
    });

    // Both buttons open the same page, the Edit profile page (it has the 3
    // layers on it). Each one has its own app: a second start inside one test
    // would keep the address of the first.
    for (final label in const ['Edit Profile', 'Privacy Controls']) {
      testWidgets(
        '$label opens the Edit page, with no new call to the backend',
        (tester) async {
          final backend = await _openProfile(tester);
          final button = tester.widget<FilledButton>(
            find.widgetWithText(FilledButton, label),
          );
          expect(button.onPressed, isNotNull);

          await tester.tap(find.text(label));
          await tester.pumpAndSettle();

          expect(find.byType(EditProfilePage), findsOneWidget);
          expect(find.byType(ProfilePage), findsNothing);
          // The profile that the tab loaded is used.
          expect(backend.profileCalls, 1);
        },
      );
    }
    testWidgets('the top Sign out button logs out and redirects to Welcome', (
      tester,
    ) async {
      await _openProfile(tester);
      await tester.tap(find.text('Sign out').first);
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
    });

    testWidgets('the bottom Sign out button logs out and redirects to Welcome', (
      tester,
    ) async {
      await _openProfile(tester);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(SecondaryButton, 'Sign out'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(ProfilePage), findsNothing);
    });
  });

  group('the room around it', () {
    testWidgets('a header under the status bar of the phone', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 47);
      addTearDown(tester.view.resetPadding);
      await _openProfile(tester);

      expect(tester.getTopLeft(find.byType(AppHeader)).dy, 47);
    });

    testWidgets('on a short screen the page scrolls, and the last part (the '
        'sign out button) ends 32 above the bottom bar', (tester) async {
      await _openProfile(tester, size: const Size(390, 600));
      final bar = tester.getRect(find.byType(AppBottomBar));

      // Before the scroll the end of the last part is under the screen.
      expect(
        tester.getRect(find.widgetWithText(SecondaryButton, 'Sign out')).bottom,
        greaterThan(600),
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -3000),
      );
      await tester.pumpAndSettle();

      final last = tester.getRect(find.widgetWithText(SecondaryButton, 'Sign out'));
      expect(last.bottom + 32, closeTo(bar.top, 0.5));
      // The header did not move: only the page under it scrolls.
      expect(tester.getTopLeft(find.byType(AppHeader)).dy, 0);
    });
  });
}

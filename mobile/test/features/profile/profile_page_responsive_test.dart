import 'package:app/app/router/app_routes.dart';
import 'package:app/app/router/main_shell.dart';
import 'package:app/app/theme/app_layout.dart';
import 'package:app/features/profile/crate_collection.dart';
import 'package:app/features/profile/profile_frame.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/features/profile/public_information_card.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/header_actions.dart';
import 'package:app/shared/widgets/secondary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Profile tab on every size of window (bonus VI.1). The page decides from its own
// width: the window minus the side bar of the tabs. A phone keeps Figma; a tablet has
// the column of the phone in the middle; from 760 of content the card of the person is
// a column of 340 on the left and the layers are on the right.

/// Maya made 6 playlists: more crates than any row shows.
FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [
      for (var i = 0; i < 6; i++)
        samplePlaylist(
          id: 'p-$i',
          title: 'Crate $i',
          creator: sampleUserId,
          creatorName: 'Maya Lin',
          updatedAt: '2026-10-1${i}T10:00:00Z',
        ),
    ];
}

Future<FakeAuthBackend> _open(
  WidgetTester tester,
  Size window, {
  FakeAuthBackend? backend,
}) async {
  final fake = backend ?? _backend();
  await pumpApp(
    tester,
    location: AppRoutes.profile,
    adapter: fake.adapter,
    window: window,
  );
  return fake;
}

/// Where the page of a tab starts in a window of [window]: after the side bar.
double _pageLeft(Size window) => MainShell.showsSideBar(window)
    ? AppLayout.sideBarWidth
    : AppLayout.railWidth;

/// The left and the width of the content of the page in a window of [window].
(double, double) _content(Size window) {
  final left = _pageLeft(window);
  final page = window.width - left;
  final side = AppLayout.sideInset(page, maxWidth: ProfileFrame.maxWidth);
  return (left + side, page - 2 * side);
}

Finder get _signOutButton => find.widgetWithText(SecondaryButton, 'Sign out');

void main() {
  setUpAll(loadAppFonts);

  group('two columns', () {
    for (final (window, crates) in [
      (const Size(1024, 768), 2),
      (const Size(1440, 900), 4),
      (const Size(1920, 1080), 4),
    ]) {
      testWidgets('$window: the card of the person is a column of 340 on the '
          'left, the layers fill the rest, $crates crates on their row', (
        tester,
      ) async {
        await _open(tester, window);
        final (left, width) = _content(window);

        final persona = tester.getRect(find.byType(ProfilePersonaCard));
        expect(persona.left, left);
        expect(persona.width, ProfileFrame.personaWidth);
        final public = tester.getRect(find.byType(PublicInformationCard));
        final end = left + ProfileFrame.personaWidth + AppLayout.columnGap;
        expect(public.left, end);
        expect(public.right, closeTo(left + width, 0.01));
        // The card of the person and the first layer start at the same height.
        expect(public.top, persona.top);
        // Sign out under the card of the person, as wide as its column.
        final signOut = tester.getRect(_signOutButton);
        expect(signOut.left, left);
        expect(signOut.width, ProfileFrame.personaWidth);
        expect(signOut.top, persona.bottom + 16);

        // As many crates as fit on the row, 8 apart, never under 171.
        final cards = find.byType(CrateCard);
        expect(cards, findsNWidgets(crates));
        final crateWidth =
            (public.width - (crates - 1) * CrateGrid.gap) / crates;
        expect(crateWidth, greaterThanOrEqualTo(CrateGrid.minCrateWidth));
        expect(tester.getRect(cards.first).left, end);
        expect(tester.getSize(cards.first).width, closeTo(crateWidth, 0.01));
        expect(find.byType(CrateRow), findsNothing);

        // The buttons of the header stand at the edge of the content.
        expect(
          tester.getRect(find.byType(HeaderActions)).right,
          closeTo(left + width, 0.01),
        );
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('1920: the content is 1124 wide at most, in the middle of the '
        'page', (tester) async {
      const window = Size(1920, 1080);
      await _open(tester, window);
      final (left, width) = _content(window);

      expect(width, ProfileFrame.maxWidth);
      final page = window.width - AppLayout.sideBarWidth;
      expect(left - AppLayout.sideBarWidth, (page - ProfileFrame.maxWidth) / 2);
    });

    testWidgets('the profile cannot be loaded: Sign out on the left, the '
        'problem on the right', (tester) async {
      const window = Size(1440, 900);
      final backend = _backend()
        ..profileAnswer = (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'The server is off (a fake, for the test).',
        );
      await _open(tester, window, backend: backend);
      final (left, _) = _content(window);

      expect(tester.getRect(_signOutButton).left, left);
      expect(
        tester.getRect(find.byType(AppBanner)).left,
        left + ProfileFrame.personaWidth + AppLayout.columnGap,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('one column on a tablet', () {
    for (final (window, crates) in [
      (const Size(768, 1024), 3),
      // A phone held sideways: a short window, the rail of the tabs.
      (const Size(844, 390), 3),
    ]) {
      testWidgets('$window: the column of the phone, the big buttons as wide as '
          'on a phone, $crates crates', (tester) async {
        await _open(tester, window);
        final page = window.width - AppLayout.railWidth;
        final padding = AppLayout.pagePadding(WindowSize.forWidth(page));
        final left = AppLayout.railWidth + padding;
        final width = page - 2 * padding;
        expect(width, lessThan(ProfileFrame.twoColumnsFrom));

        final persona = tester.getRect(find.byType(ProfilePersonaCard));
        expect((persona.left, persona.width), (left, width));
        expect(
          tester.getRect(find.byType(PublicInformationCard)).top,
          greaterThan(persona.bottom),
        );
        // Edit Profile in the middle of the card, about as wide as on a phone.
        final edit = tester.getRect(
          find.widgetWithText(SecondaryButton, 'Edit Profile'),
        );
        expect(edit.width, ProfileFrame.buttonMaxWidth);
        expect(edit.center.dx, closeTo(persona.center.dx, 0.01));
        final signOut = tester.getRect(_signOutButton);
        expect(signOut.width, ProfileFrame.buttonMaxWidth);
        expect(signOut.center.dx, closeTo(persona.center.dx, 0.01));

        expect(find.byType(CrateCard), findsNWidgets(crates));
        expect(
          tester.getSize(find.byType(CrateCard).first).width,
          closeTo((width - (crates - 1) * CrateGrid.gap) / crates, 0.01),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('320 x 568: the phone keeps the 2 crates of Figma', (
    tester,
  ) async {
    await _open(tester, const Size(320, 568));

    expect(find.byType(CrateRow), findsOneWidget);
    expect(find.byType(CrateGrid), findsNothing);
    expect(find.byType(CrateCard), findsNWidgets(2));
    final persona = tester.getRect(find.byType(ProfilePersonaCard));
    expect((persona.left, persona.width), (20, 280));
    expect(tester.getSize(_signOutButton).width, 280);
    expect(tester.takeException(), isNull);
  });
}

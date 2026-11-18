import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/features/profile/my_profile_button.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The round profile button of the top bars of the design (Create Room and its review, Now Playing, Settings,
// the friends, the other profiles, the sheets of the playlists...): the picture of the user, and not the
// person in a cyan circle (2026-11-18: "my profile picture comes from my Google account, and the top of Create
// Room shows a blue icon"). A Premium account has the ring of the primary color, like everywhere.

const _google = 'https://lh3.googleusercontent.com/a/me=s256-c';

FakeAuthBackend _backend({String? picture, String? plan}) {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..profile = {...sampleProfile(), 'avatar_url': picture, 'plan': ?plan};
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location, {
  bool settle = true,
  bool signedIn = true,
}) {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: location,
    signedIn: signedIn,
    adapter: backend.adapter,
    settle: settle,
    settleTime: settle ? const Duration(milliseconds: 100) : Duration.zero,
  );
}

Finder get _button => find.byType(MyProfileButton);

Finder get _picture =>
    find.descendant(of: _button, matching: find.byType(AppAvatar));

/// The person of the design, in the cyan circle (the picture that cannot be loaded draws a person too, on a
/// dark disc: look at [_picture] to know which one it is).
Finder get _cyanPerson =>
    find.descendant(of: _button, matching: iconNamed('user_round.svg'));

String _address(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('on Create Room (the page of the report)', () {
    testWidgets(
      'shows the picture of the Google account, not the cyan person',
      (tester) async {
        await _open(tester, _backend(picture: _google), AppRoutes.createRoom);

        expect(_button, findsOneWidget);
        final image = tester.widget<AppAvatar>(_picture).image;
        expect(image, isA<NetworkImage>());
        expect((image! as NetworkImage).url, _google);
      },
    );

    testWidgets('the picture fills the same circle of 32, in the same place of '
        '44 by 44', (tester) async {
      await _open(tester, _backend(picture: _google), AppRoutes.createRoom);

      expect(tester.getSize(_picture), const Size(32, 32));
      final area = tester.getRect(find.byTooltip('Profile'));
      expect(area.size, const Size(44, 44));
      expect(tester.getRect(_picture).center, area.center);
    });

    testWidgets(
      'a user with no picture keeps the cyan circle with the person',
      (tester) async {
        await _open(tester, _backend(), AppRoutes.createRoom);

        expect(_picture, findsNothing);
        expect(_cyanPerson, findsOneWidget);
      },
    );

    testWidgets('the cyan person shows while the profile loads, then the '
        'picture', (tester) async {
      // The backend holds its answer until the test lets it go.
      final gate = Completer<ResponseBody>();
      final backend = _backend(picture: _google)
        ..profileAnswer = (options) => gate.future;
      await _open(tester, backend, AppRoutes.createRoom);

      expect(_button, findsOneWidget);
      expect(_picture, findsNothing);
      expect(_cyanPerson, findsOneWidget);

      gate.complete(jsonAnswer(jsonEncode(backend.profile), 200));
      await tester.pumpAndSettle();
      // (A picture that cannot be loaded draws a person too, on a dark disc: the picture is the proof.)
      expect(_picture, findsOneWidget);
    });

    testWidgets(
      'a profile that cannot be loaded leaves the cyan person, with no '
      'error',
      (tester) async {
        await _open(
          tester,
          _backend(picture: _google)..profileAnswer = _serverIsOff,
          AppRoutes.createRoom,
        );

        expect(_picture, findsNothing);
        expect(_cyanPerson, findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'a Premium account has the ring of the primary color inside the '
      'same 32',
      (tester) async {
        await _open(
          tester,
          _backend(picture: _google, plan: 'PREMIUM'),
          AppRoutes.createRoom,
        );

        expect(tester.widget<AppAvatar>(_picture).premium, isTrue);
        expect(
          find.descendant(of: _button, matching: find.byType(PremiumRing)),
          findsOneWidget,
        );
        expect(tester.getSize(_picture), const Size(32, 32));
      },
    );

    testWidgets('a Free account has no ring', (tester) async {
      await _open(
        tester,
        _backend(picture: _google, plan: 'FREE'),
        AppRoutes.createRoom,
      );

      expect(tester.widget<AppAvatar>(_picture).premium, isFalse);
      expect(
        find.descendant(of: _button, matching: find.byType(PremiumRing)),
        findsNothing,
      );
    });

    testWidgets('a tap opens the Profile tab', (tester) async {
      final router = await _open(
        tester,
        _backend(picture: _google),
        AppRoutes.createRoom,
      );

      await tester.tap(_button);
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('is still the button Profile for a screen reader', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(tester, _backend(picture: _google), AppRoutes.createRoom);

      expect(find.byTooltip('Profile'), findsOneWidget);
      handle.dispose();
    });
  });

  group('on the other pages that have the top bar of the design', () {
    for (final page in [
      ('Settings', AppRoutes.settings),
      ('the friends', AppRoutes.friends),
    ]) {
      testWidgets('${page.$1} shows the picture of the user too', (
        tester,
      ) async {
        await _open(tester, _backend(picture: _google), page.$2);

        final image = tester.widget<AppAvatar>(_picture).image;
        expect(image, isA<NetworkImage>());
        expect((image! as NetworkImage).url, _google);
      });
    }

    testWidgets(
      'Settings before the log in (to change the server) shows the cyan person '
      'and does not ask for a profile',
      (tester) async {
        final backend = _backend(picture: _google);
        await _open(tester, backend, AppRoutes.settings, signedIn: false);

        expect(_button, findsOneWidget);
        expect(_picture, findsNothing);
        expect(_cyanPerson, findsOneWidget);
        // No call to the backend for a profile that nobody can read yet.
        expect(backend.profileCalls, 0);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'a picture that the user sent (an address of the backend) shows '
      'as well',
      (tester) async {
        const sent = 'http://localhost:8000/media/avatars/me.jpg';
        await _open(tester, _backend(picture: sent), AppRoutes.createRoom);

        final image = tester.widget<AppAvatar>(_picture).image;
        expect((image! as NetworkImage).url, sent);
      },
    );
  });
}

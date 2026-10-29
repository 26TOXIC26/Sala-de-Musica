import 'dart:async';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/profile/edit_profile_form.dart';
import 'package:app/features/profile/edit_profile_page.dart';
import 'package:app/features/profile/photo_field.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_text_field.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Edit profile page and the backend (mini phase 2.9): it starts from the
// profile that the Profile tab loaded, it asks the backend only when that profile
// is not there (the page opened by its address), and the arrow goes back to the
// Profile tab. The places of everything are in `edit_profile_form_test.dart`.

// What the real backend answers for alice (read on 2026-10-23).
Map<String, Object?> _alice() => {
  'id': '68b53d36-6477-48ac-b1c1-5bd535e9d10d',
  'email': 'alice@42.fr',
  'display_name': 'Alice Wonder',
  'avatar_url': null,
  'public_bio': 'Electronic & Synthwave lover from Paris',
  'friends_only_bio': 'Call me on Signal: +33612345678',
  'private_notes': 'Secret VIP Spotify playlist playlist_xyz',
  'music_preferences': ['Electronic', 'Synthwave', 'French Touch'],
  'date_joined': '2026-10-18T17:33:58.397506Z',
};

/// A fake backend that knows the login of the tests.
FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

/// The server is off: the call to the profile cannot be made.
Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

/// Starts the app on [location] (a window tall enough to show the whole form).
Future<void> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  String location = AppRoutes.editProfile,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 1900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
  );
}

/// The text that is in the field with this label.
String _textIn(WidgetTester tester, String label) {
  final field = find.widgetWithText(AppTextField, label);
  return tester
      .widget<TextField>(
        find.descendant(of: field, matching: find.byType(TextField)),
      )
      .controller!
      .text;
}

void main() {
  setUpAll(loadAppFonts);

  group('opened by its address (a reload of the page)', () {
    testWidgets('it loads the profile once and shows the form, with no bottom '
        'bar', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      expect(backend.profileCalls, 1);
      expect(
        backend.log,
        contains('GET users/me/ Bearer ${fakeLogin.accessToken}'),
      );
      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.byType(EditProfileForm), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
    });

    testWidgets('on a phone with a home line the button Save changes stays '
        'above it (24 above the line)', (tester) async {
      tester.view.padding = const FakeViewPadding(bottom: 34);
      addTearDown(tester.view.resetPadding);
      final backend = _backend();
      await _open(tester, backend);

      expect(tester.getRect(find.byType(PrimaryButton)).bottom, 1900 - 34 - 24);
    });

    testWidgets('the form starts with what the backend has (and nothing of '
        'the Figma sample)', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      expect(_textIn(tester, 'Display name'), 'Alice Wonder');
      expect(_textIn(tester, 'Email'), 'alice@42.fr');
      expect(find.byType(PhotoField), findsOneWidget);
      expect(
        tester.widget<AppAvatar>(find.byType(AppAvatar).first).image,
        isNull,
      );
      expect(
        _textIn(tester, 'Public bio'),
        'Electronic & Synthwave lover from Paris',
      );
      expect(
        _textIn(tester, 'Friends-only bio'),
        'Call me on Signal: +33612345678',
      );
      expect(
        _textIn(tester, 'Private notes'),
        'Secret VIP Spotify playlist playlist_xyz',
      );
      for (final genre in ['Electronic', 'Synthwave', 'French Touch']) {
        expect(find.widgetWithText(StatusPill, genre), findsOneWidget);
      }
      // "Synthwave" is one of the suggestions, but the user has it.
      expect(find.widgetWithText(StatusPill, 'House'), findsOneWidget);
      expect(find.widgetWithText(StatusPill, 'Synthwave'), findsOneWidget);
      expect(find.text('Maya Lin'), findsNothing);
      expect(find.text('Soul'), findsNothing);
    });

    testWidgets('the photo of the backend is in the ring', (tester) async {
      final backend = _backend()
        ..profile = {..._alice(), 'avatar_url': 'https://example.com/me.png'};
      await _open(tester, backend);

      expect(
        (tester.widget<AppAvatar>(find.byType(AppAvatar).first).image!
                as NetworkImage)
            .url,
        'https://example.com/me.png',
      );
    });

    testWidgets('a profile with empty texts gives empty fields (no "null")', (
      tester,
    ) async {
      final backend = _backend()
        ..profile = {
          ..._alice(),
          'public_bio': null,
          'friends_only_bio': '',
          'music_preferences': <Object?>[],
        };
      await _open(tester, backend);

      expect(_textIn(tester, 'Public bio'), '');
      expect(_textIn(tester, 'Friends-only bio'), '');
      expect(find.textContaining('null'), findsNothing);
      expect(find.text('0 / 300'), findsOneWidget);
    });
  });

  group('while it loads', () {
    testWidgets('the top bar without Save, and a spinner', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..profileAnswer = (options) async {
          await answer.future;
          return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
        };
      await _open(tester, backend, settle: false);

      expect(find.byType(AppTopBar), findsOneWidget);
      expect(find.text('Edit profile'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byType(TopBarTextAction), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(find.byType(EditProfileForm), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.semanticsLabel, 'Loading your profile');
      expect(spinner.color, AppColors.accentCyan);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(EditProfileForm), findsOneWidget);
      expect(find.byType(TopBarTextAction), findsOneWidget);
    });

    testWidgets('the spinner is in the middle, 56 under the content start', (
      tester,
    ) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..profileAnswer = (options) async {
          await answer.future;
          return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
        };
      await _open(tester, backend, settle: false);

      // 64 (the top bar) + 24 + 56 = 144, and the spinner is 36 wide.
      final spinner = tester.getRect(find.byType(CircularProgressIndicator));
      expect(spinner.center.dx, 195);
      expect(spinner.top, 144);

      answer.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the arrow works while it loads', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..profileAnswer = (options) async {
          await answer.future;
          return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
        };
      await _open(tester, backend, settle: false);

      await tester.tap(find.byTooltip('Back'));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(EditProfilePage), findsNothing);
      answer.complete();
      await tester.pumpAndSettle();
    });
  });

  group('when it fails', () {
    testWidgets('the server is off: a banner with the sentence of the app and '
        'Try again, and no form', (tester) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(banner.linkLabel, 'Try again');
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(EditProfileForm), findsNothing);
      // The top bar is there, without Save: there is nothing to save.
      expect(find.byType(AppTopBar), findsOneWidget);
      expect(find.byType(TopBarTextAction), findsNothing);
      expect(find.byType(PrimaryButton), findsNothing);
    });

    testWidgets('the banner is under the top bar, with 20 at the sides', (
      tester,
    ) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.right, 370);
      // 64 (the top bar) + 24.
      expect(banner.top, 88);
    });

    testWidgets('it does not try again by itself (the user decides)', (
      tester,
    ) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      await tester.pump(const Duration(seconds: 10));

      expect(backend.profileCalls, 1);
      expect(find.byType(AppBanner), findsOneWidget);
    });

    testWidgets('a crash of the server: the sentence of the app, not the text '
        'of the server', (tester) async {
      final backend = _backend()
        ..profileAnswer = (options) async => ResponseBody.fromString(
          '<html>Server Error (500)</html>',
          500,
          headers: {
            Headers.contentTypeHeader: ['text/html'],
          },
        );
      await _open(tester, backend);

      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        'The server has a problem. Try again in a moment.',
      );
      expect(find.textContaining('Server Error'), findsNothing);
    });

    testWidgets('Try again: the spinner, then the form when the server is '
        'back', (tester) async {
      var serverIsBack = false;
      final answer = Completer<void>();
      final backend = _backend()
        ..profile = _alice()
        ..profileAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          await answer.future;
          return jsonAnswer(
            '{"id": "u1", "email": "alice@42.fr", "display_name": "Alice Wonder"}',
            200,
          );
        };
      await _open(tester, backend);
      expect(find.byType(AppBanner), findsOneWidget);

      serverIsBack = true;
      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(AppBanner), findsNothing);

      answer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.byType(EditProfileForm), findsOneWidget);
      expect(_textIn(tester, 'Display name'), 'Alice Wonder');
      expect(backend.profileCalls, 2);
    });

    testWidgets('Try again with a server that is still off: the banner comes '
        'back', (tester) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsOneWidget);
      expect(backend.profileCalls, 2);
    });

    testWidgets('the arrow still goes back to the Profile tab', (tester) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('a login that is dead (the renewal is refused too) sends the '
        'user to Welcome', (tester) async {
      final backend = _backend()
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';
      await _open(tester, backend, settle: false);
      // The fake backend takes a moment to refuse the renewal (a timer).
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(EditProfilePage), findsNothing);
    });
  });

  group('the way in and out', () {
    testWidgets('a user who is not signed in cannot open it: Welcome', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 1900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = _backend();

      await pumpApp(
        tester,
        location: AppRoutes.editProfile,
        signedIn: false,
        adapter: backend.adapter,
      );

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(EditProfilePage), findsNothing);
      expect(backend.profileCalls, 0);
    });

    testWidgets('the arrow goes to the Profile tab, which shows the profile '
        'that it had (no new call)', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend, location: AppRoutes.profile);

      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfilePage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfilePage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(AppBottomBar), findsOneWidget);
      expect(find.text('Alice Wonder'), findsOneWidget);
      expect(backend.profileCalls, 1);
    });

    testWidgets('the arrow goes to the Profile tab even when the page was '
        'opened by its address (nothing is behind it)', (tester) async {
      final backend = _backend();
      await _open(tester, backend);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(EditProfilePage), findsNothing);
    });
  });
}

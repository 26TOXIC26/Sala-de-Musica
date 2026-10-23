import 'dart:async';

import 'package:app/app/music_room_app.dart';
import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/data/my_profile_controller.dart';
import 'package:app/features/profile/friends_only_card.dart';
import 'package:app/features/profile/private_vault_card.dart';
import 'package:app/features/profile/profile_avatar.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/profile/profile_persona_card.dart';
import 'package:app/features/profile/public_information_card.dart';
import 'package:app/features/settings/settings_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_header.dart';
import 'package:app/shared/widgets/genre_chip.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// What the Profile page does with the backend (mini phase 2.8): it loads the
// profile (`GET users/me/`), shows a spinner while it waits, shows an error with
// *Try again* when it fails, and shows what the user really has. The places of
// everything are in `profile_page_test.dart`.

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

/// Opens the Profile tab (a window that shows the whole page).
Future<void> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 1500);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: AppRoutes.profile,
    adapter: backend.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
  );
}

/// The server is off: the call to the profile cannot be made.
Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the profile that the user really has', () {
    testWidgets('the name, the texts and the genres of the backend', (
      tester,
    ) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      expect(backend.profileCalls, 1);
      expect(find.text('Alice Wonder'), findsOneWidget);
      expect(
        find.text('Electronic & Synthwave lover from Paris'),
        findsOneWidget,
      );
      expect(find.text('Call me on Signal: +33612345678'), findsOneWidget);
      expect(
        find.text('Secret VIP Spotify playlist playlist_xyz'),
        findsOneWidget,
      );
      for (final genre in ['Electronic', 'Synthwave', 'French Touch']) {
        expect(find.widgetWithText(GenreChip, genre), findsOneWidget);
      }
      // The sample of Figma is gone.
      expect(find.text('Maya Lin'), findsNothing);
      expect(find.text('Soul'), findsNothing);
    });

    testWidgets('the email is shown with its middle hidden', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      expect(find.text('a***@42.fr'), findsOneWidget);
      expect(find.text('alice@42.fr'), findsNothing);
    });

    testWidgets('the call has the token of the login', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      expect(
        backend.log,
        contains('GET users/me/ Bearer ${fakeLogin.accessToken}'),
      );
    });

    testWidgets('a user with no picture address has no picture (the person '
        'icon, in the header and in the card)', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      final header = tester.widget<AppAvatar>(
        find.descendant(
          of: find.byType(AppHeader),
          matching: find.byType(AppAvatar),
        ),
      );
      expect(header.image, isNull);
      final card = tester.widget<ProfilePersonaCard>(
        find.byType(ProfilePersonaCard),
      );
      expect(card.image, isNull);
    });

    testWidgets('a picture address becomes the picture of the header and of '
        'the card', (tester) async {
      final backend = _backend()
        ..profile = {..._alice(), 'avatar_url': 'https://example.com/me.png'};
      await _open(tester, backend);

      final header = tester.widget<AppAvatar>(
        find.descendant(
          of: find.byType(AppHeader),
          matching: find.byType(AppAvatar),
        ),
      );
      expect(header.image, isA<NetworkImage>());
      expect((header.image! as NetworkImage).url, 'https://example.com/me.png');
      final card = tester.widget<ProfilePersonaCard>(
        find.byType(ProfilePersonaCard),
      );
      expect((card.image! as NetworkImage).url, 'https://example.com/me.png');
    });

    testWidgets('a picture that cannot be loaded shows the person (no crash)', (
      tester,
    ) async {
      // In the tests every picture from the network fails (the status is 400).
      final backend = _backend()
        ..profile = {..._alice(), 'avatar_url': 'https://example.com/me.png'};
      await _open(tester, backend);
      await tester.pump(const Duration(milliseconds: 200));

      expect(tester.takeException(), isNull);
      // The big picture shows the person icon.
      expect(
        find.descendant(
          of: find.byType(ProfileAvatar),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SvgPicture &&
                widget.bytesLoader.toString().contains('user_round.svg'),
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('what the user has not written', () {
    testWidgets('a short sentence in each empty place, in the muted color', (
      tester,
    ) async {
      final backend = _backend()
        ..profile = {
          ..._alice(),
          'public_bio': null,
          'friends_only_bio': '',
          'private_notes': '   ',
          'music_preferences': <Object?>[],
        };
      await _open(tester, backend);

      for (final text in const [
        'No bio yet.',
        'Nothing shared with friends yet.',
        'No private notes yet.',
        'No genres yet.',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
        expect(
          tester.widget<Text>(find.text(text)).style!.color,
          AppColors.textMuted,
          reason: text,
        );
      }
      expect(find.byType(GenreChip), findsNothing);
      // The page is still all there.
      expect(find.byType(PublicInformationCard), findsOneWidget);
      expect(find.byType(FriendsOnlyCard), findsOneWidget);
      expect(find.byType(PrivateVaultCard), findsOneWidget);
    });

    testWidgets('a text that is written has no such sentence', (tester) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);

      expect(find.text('No bio yet.'), findsNothing);
      expect(find.text('Nothing shared with friends yet.'), findsNothing);
      expect(find.text('No private notes yet.'), findsNothing);
      expect(find.text('No genres yet.'), findsNothing);
    });
  });

  group('while it loads', () {
    testWidgets('a spinner, no card, the header and the gear', (tester) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..profileAnswer = (options) async {
          await answer.future;
          return jsonAnswer('{"id": "u1", "email": "a@b.cc"}', 200);
        };
      await _open(tester, backend, settle: false);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .semanticsLabel,
        'Loading your profile',
      );
      expect(
        tester
            .widget<CircularProgressIndicator>(
              find.byType(CircularProgressIndicator),
            )
            .color,
        AppColors.accentCyan,
      );
      expect(find.byType(ProfilePersonaCard), findsNothing);
      expect(find.byType(PublicInformationCard), findsNothing);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.byType(AppHeader), findsOneWidget);
      expect(find.byTooltip('Settings'), findsOneWidget);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(ProfilePersonaCard), findsOneWidget);
    });
  });

  group('when it fails', () {
    testWidgets('the server is off: a banner with the sentence of the app and '
        'Try again, and no card', (tester) async {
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
      expect(find.byType(ProfilePersonaCard), findsNothing);
      expect(find.byType(PublicInformationCard), findsNothing);
      expect(find.byType(FriendsOnlyCard), findsNothing);
      expect(find.byType(PrivateVaultCard), findsNothing);
    });

    testWidgets('it does not try again by itself (the user decides)', (
      tester,
    ) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      // Riverpod 3 would try again after 200 ms, 400 ms, 800 ms...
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

    testWidgets('Try again: the spinner, then the profile when the server is '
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

      // It waits: the spinner, and no banner any more.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(AppBanner), findsNothing);

      answer.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Alice Wonder'), findsOneWidget);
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

    testWidgets('the gear still opens Settings (a wrong server address is '
        'fixed there)', (tester) async {
      final backend = _backend()..profileAnswer = _serverIsOff;
      await _open(tester, backend);

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsPage), findsOneWidget);
    });

    testWidgets('a login that is dead (the renewal is refused too) sends the '
        'user to Welcome', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      expect(find.byType(ProfilePage), findsOneWidget);

      // The backend forgets the tokens: the next call is refused, and so is the
      // renewal. (Loading the profile again is what makes the call.)
      backend
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';
      final container = ProviderScope.containerOf(
        tester.element(find.byType(MusicRoomApp)),
        listen: false,
      );
      // The fake backend takes a moment to refuse the renewal (a timer), so the
      // clock of the test must move.
      unawaited(container.read(myProfileProvider.notifier).reload());
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
    });
  });

  group('the page keeps the data', () {
    testWidgets('changing tab and coming back does not load it again', (
      tester,
    ) async {
      final backend = _backend()..profile = _alice();
      await _open(tester, backend);
      expect(backend.profileCalls, 1);

      Finder tab(String label) => find.descendant(
        of: find.byType(AppBottomBar),
        matching: find.text(label),
      );
      await tester.tap(tab('Events'));
      await tester.pumpAndSettle();
      await tester.tap(tab('Profile'));
      await tester.pumpAndSettle();

      expect(backend.profileCalls, 1);
      expect(find.text('Alice Wonder'), findsOneWidget);
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/friends/find_people_view.dart';
import 'package:app/features/friends/friends_page.dart';
import 'package:app/features/friends/person_card.dart';
import 'package:app/features/friends/request_card.dart';
import 'package:app/features/people/other_profile_page.dart';
import 'package:app/features/profile/edit_profile_page.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The page of another user (mini phase 2.16): `/profile/<id>`. The look is in
// `other_profile_view_test.dart`; here the page talks to the fake backend, and the
// pages that open it (the lists of the Friends page) are tried.

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location, {
  bool? signedIn,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 900);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: location,
    signedIn: signedIn,
    adapter: backend.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
  );
}

String _address(GoRouter router) {
  return router.routeInformationProvider.value.uri.path;
}

/// The address of the page on top, also when it was opened with `push`.
String _top(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

Finder get _lock => find.text('Become friends to see this.');

void main() {
  setUpAll(loadAppFonts);

  group('the page', () {
    testWidgets('the top bar: the arrow, the title Listener profile, and the '
        'profile button; no bottom bar', (tester) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-finn'));

      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Listener profile'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('while it loads: a cyan spinner "Loading the profile", then '
        'the profile', (tester) async {
      final backend = _backend();
      final answer = Completer<ResponseBody>();
      backend.userAnswer = (options) => answer.future;
      await _open(
        tester,
        backend,
        AppRoutes.otherProfileOf('u-finn'),
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 100));

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
      expect(spinner.semanticsLabel, 'Loading the profile');
      expect(find.text('Finn Park'), findsNothing);

      answer.complete(
        jsonAnswer(
          jsonEncode(
            samplePeople().firstWhere((person) => person['id'] == 'u-finn'),
          ),
          200,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Finn Park'), findsOneWidget);
    });

    testWidgets('a stranger: GET users/{id}/, the public information, the '
        'lock, and the button Add friend', (tester) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));

      expect(backend.profilesRead, ['u-finn']);
      expect(find.text('Finn Park'), findsOneWidget);
      expect(find.text('Late night selector'), findsOneWidget);
      expect(find.text('Deep House'), findsOneWidget);
      expect(find.text('Techno'), findsOneWidget);
      expect(find.text('Ambient'), findsOneWidget);
      expect(_lock, findsOneWidget);
      final button = tester.widget<PrimaryButton>(find.byType(PrimaryButton));
      expect(button.label, 'Add friend');
    });

    testWidgets('the view starts at (20, 88): 64 for the top bar and 24 above, '
        'and the button is 318 x 52', (tester) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-finn'));

      expect(tester.getTopLeft(find.text('Finn Park')).dy, greaterThan(88));
      final button = tester.getRect(find.byType(PrimaryButton));
      expect(button, const Rect.fromLTWH(36, 260, 318, 52));
    });

    testWidgets('a friend: the friends-only text, the pill Friends, no lock', (
      tester,
    ) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-bob'));

      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(find.text('Playing bass at weekend jams'), findsOneWidget);
      expect(_lock, findsNothing);
      expect(find.widgetWithText(StatusPill, 'Friends'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
    });

    testWidgets('a person that the user asked and who refused (Eve): the pill '
        'Request declined, no button, and still the lock', (tester) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-eve'));

      expect(find.text('Eve Hart'), findsOneWidget);
      // Not "Request sent" for ever: the user is told.
      expect(find.text('Request sent'), findsNothing);
      expect(
        find.widgetWithText(StatusPill, 'Request declined'),
        findsOneWidget,
      );
      expect(find.byType(PrimaryButton), findsNothing);
      expect(_lock, findsOneWidget);
    });

    testWidgets('a person who asked the user: the button Accept', (
      tester,
    ) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-cara'));

      expect(find.text('Cara Nel'), findsOneWidget);
      expect(
        tester.widget<PrimaryButton>(find.byType(PrimaryButton)).label,
        'Accept',
      );
      expect(_lock, findsOneWidget);
    });

    testWidgets('a profile with the friends-only text is a friend, whatever '
        'the friendships say', (tester) async {
      final backend = _backend()..friendships = [];
      backend.userAnswer = (options) async => jsonAnswer(
        jsonEncode({
          ...samplePeople().firstWhere((p) => p['id'] == 'u-bob'),
          'friends_only_bio': 'Hello friend',
        }),
        200,
      );
      await _open(tester, backend, AppRoutes.otherProfileOf('u-bob'));

      expect(find.text('Hello friend'), findsOneWidget);
      expect(find.widgetWithText(StatusPill, 'Friends'), findsOneWidget);
    });
  });

  group('the button', () {
    testWidgets('Add friend: POST users/friendships/, the pill Request sent, '
        'and no new read of the profile or of the friendships', (tester) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));

      await tester.tap(find.text('Add friend'));
      await tester.pumpAndSettle();

      expect(backend.requestsSent, ['u-finn']);
      expect(find.text('Request sent'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      expect(backend.profilesRead, ['u-finn']);
      expect(backend.friendshipsCalls, 1);
      // Still a stranger: the lock stays until the person accepts.
      expect(_lock, findsOneWidget);
    });

    testWidgets('a refusal of the backend: a snack bar, and the button '
        'is back', (tester) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));
      backend.sendAnswer = (options) async => ResponseBody.fromString(
        '<html>IntegrityError</html>',
        500,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      );

      await tester.tap(find.text('Add friend'));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('Add friend'), findsOneWidget);
      expect(find.text('Request sent'), findsNothing);
    });

    testWidgets('Accept: POST accept, the profile is read again, and now the '
        'friends-only text shows, with the pill Friends', (tester) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('u-cara'));
      expect(find.text('Crate-digging on Sundays'), findsNothing);

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(backend.answers, ['accept f-3']);
      expect(backend.profilesRead, ['u-cara', 'u-cara']);
      expect(find.text('Crate-digging on Sundays'), findsOneWidget);
      expect(_lock, findsNothing);
      expect(find.widgetWithText(StatusPill, 'Friends'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
    });

    testWidgets('while the profile is read again after Accept the page stays '
        '(no spinner)', (tester) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('u-cara'));
      final answer = Completer<ResponseBody>();
      backend.userAnswer = (options) => answer.future;

      await tester.tap(find.text('Accept'));
      // (With a spinner on the page this would never settle: it turns forever.)
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Cara Nel'), findsOneWidget);

      answer.complete(
        jsonAnswer(
          jsonEncode({
            ...samplePeople().firstWhere((p) => p['id'] == 'u-cara'),
            'friends_only_bio': 'Crate-digging on Sundays',
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Crate-digging on Sundays'), findsOneWidget);
    });

    testWidgets('the friendships do not load: the profile shows with no '
        'button', (tester) async {
      final backend = _backend();
      backend.friendshipsAnswer = _serverIsOff;
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));

      expect(find.text('Finn Park'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);
      // The pills: Everyone, Friends only, and the 3 genres (nothing for the
      // person under the name).
      expect(find.byType(StatusPill), findsNWidgets(5));
    });

    testWidgets('the friendships load after the profile: the button comes '
        'when they are there', (tester) async {
      final backend = _backend();
      final answer = Completer<ResponseBody>();
      backend.friendshipsAnswer = (options) => answer.future;
      await _open(
        tester,
        backend,
        AppRoutes.otherProfileOf('u-finn'),
        settle: false,
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Finn Park'), findsOneWidget);
      expect(find.byType(PrimaryButton), findsNothing);

      answer.complete(jsonAnswer(jsonEncode(sampleFriendships()), 200));
      await tester.pumpAndSettle();

      expect(find.byType(PrimaryButton), findsOneWidget);
    });
  });

  group('when it fails', () {
    testWidgets('the server is off: a banner with the sentence of the app, '
        'and Try again reads it again', (tester) async {
      final backend = _backend();
      backend.userAnswer = _serverIsOff;
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Finn Park'), findsNothing);
      backend.userAnswer = null;

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(backend.profilesRead, ['u-finn', 'u-finn']);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Finn Park'), findsOneWidget);
    });

    testWidgets('it does not try again by itself', (tester) async {
      final backend = _backend();
      backend.userAnswer = _serverIsOff;
      await _open(tester, backend, AppRoutes.otherProfileOf('u-finn'));

      await tester.pump(const Duration(seconds: 10));

      expect(backend.profilesRead, ['u-finn']);
    });

    testWidgets('a person that does not exist (404): the sentence Not found. '
        'with Try again', (tester) async {
      await _open(tester, _backend(), AppRoutes.otherProfileOf('u-ghost'));

      expect(find.text('Not found.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('an id that needs care in an address is read back as it was', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.otherProfileOf('a b'));

      expect(backend.profilesRead, ['a b']);
    });
  });

  group('the way in and out', () {
    testWidgets('the address is /profile/<id>', (tester) async {
      final router = await _open(
        tester,
        _backend(),
        AppRoutes.otherProfileOf('u-bob'),
      );

      expect(_address(router), '/profile/u-bob');
    });

    testWidgets('/profile/edit is the Edit profile page, not an id', (
      tester,
    ) async {
      await _open(tester, _backend(), AppRoutes.editProfile);

      expect(find.byType(EditProfilePage), findsOneWidget);
      expect(find.byType(OtherProfilePage), findsNothing);
    });

    testWidgets('/profile/friends is the Friends page, not an id', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend, AppRoutes.friends);

      expect(find.byType(FriendsPage), findsOneWidget);
      expect(find.byType(OtherProfilePage), findsNothing);
      expect(backend.profilesRead, isEmpty);
    });

    testWidgets('opened by its address: the arrow goes to Friends', (
      tester,
    ) async {
      final router = await _open(
        tester,
        _backend(),
        AppRoutes.otherProfileOf('u-bob'),
      );

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.friends);
    });

    testWidgets('opened from another page (not Friends): the arrow goes back '
        'to that page', (tester) async {
      final router = await _open(tester, _backend(), AppRoutes.profile);

      unawaited(router.push(AppRoutes.otherProfileOf('u-bob')));
      await tester.pumpAndSettle();
      expect(find.byType(OtherProfilePage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.profile);
      expect(find.byType(OtherProfilePage), findsNothing);
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('the profile button goes to the Profile tab', (tester) async {
      final router = await _open(
        tester,
        _backend(),
        AppRoutes.otherProfileOf('u-bob'),
      );

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('the id of the user: the page sends them to the Profile tab', (
      tester,
    ) async {
      final router = await _open(
        tester,
        _backend(),
        AppRoutes.otherProfileOf(sampleUserId),
      );

      expect(_address(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.byType(OtherProfilePage), findsNothing);
    });

    testWidgets('a user who is not signed in cannot open it: Welcome', (
      tester,
    ) async {
      final backend = _backend();
      await _open(
        tester,
        backend,
        AppRoutes.otherProfileOf('u-bob'),
        signedIn: false,
      );

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(backend.profilesRead, isEmpty);
    });
  });

  group('the pages that open it', () {
    testWidgets('a friend of the list: the page of the friend, and the arrow '
        'comes back to the list', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);

      await tester.tap(find.byType(PersonRow).first);
      await tester.pumpAndSettle();

      expect(_top(router), '/profile/u-bob');
      expect(find.byType(OtherProfilePage), findsOneWidget);
      expect(find.text('Playing bass at weekend jams'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(_address(router), AppRoutes.friends);
      expect(find.byType(PersonRow), findsNWidgets(2));
      // One read for the list, and one silent read when the profile opened (to show
      // what the person did since); coming back reads nothing more.
      expect(backend.friendshipsCalls, 2);
    });

    testWidgets('a card of Requests: the page of the person; back comes to '
        'the tab Requests', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Requests 1'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(RequestCard));
      await tester.pumpAndSettle();

      expect(_top(router), '/profile/u-cara');
      expect(find.text('Cara Nel'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).selectedIndex, 1);
      expect(find.byType(RequestCard), findsOneWidget);
    });

    testWidgets('the page reads the profile again each time that it opens: a '
        'person who became a friend shows the friends-only text', (
      tester,
    ) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Requests 1'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(RequestCard));
      await tester.pumpAndSettle();
      expect(_lock, findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // The user accepts Cara on the card, and opens her page again.
      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Friends 3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cara Nel'));
      await tester.pumpAndSettle();

      expect(_top(router), '/profile/u-cara');
      expect(backend.profilesRead, ['u-cara', 'u-cara']);
      expect(find.text('Crate-digging on Sundays'), findsOneWidget);
      expect(_lock, findsNothing);
    });

    testWidgets('a card of Sent: the page of the person', (tester) async {
      final backend = _backend()
        ..friendships = [
          ...sampleFriendships(),
          friendshipRow(
            id: 'f-5',
            senderId: sampleUserId,
            senderName: 'Maya Lin',
            receiverId: 'u-finn',
            receiverName: 'Finn Park',
            status: 'PENDING',
          ),
        ];
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Sent'));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(RequestCard));
      await tester.pumpAndSettle();

      expect(_top(router), '/profile/u-finn');
      expect(find.text('Request sent'), findsOneWidget);
    });

    testWidgets('a card of Find people: the page of the person; back comes '
        'to the tab Find people', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Find people'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'finn');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(PersonCard));
      await tester.pumpAndSettle();

      expect(_top(router), '/profile/u-finn');
      expect(find.text('Finn Park'), findsOneWidget);
      expect(_lock, findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(FindPeopleView), findsOneWidget);
    });

    testWidgets('the button of a card keeps its own tap: Add friend does not '
        'open the page', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Find people'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'finn');
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add friend'));
      await tester.pumpAndSettle();

      expect(backend.requestsSent, ['u-finn']);
      expect(_address(router), AppRoutes.friends);
    });

    testWidgets('Accept on a card of Requests does not open the page', (
      tester,
    ) async {
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.friends);
      await tester.tap(find.text('Requests 1'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Accept'));
      await tester.pumpAndSettle();

      expect(backend.answers, ['accept f-3']);
      expect(_address(router), AppRoutes.friends);
    });
  });
}

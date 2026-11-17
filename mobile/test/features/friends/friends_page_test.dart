import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/friends/find_people_view.dart';
import 'package:app/features/friends/friends_page.dart';
import 'package:app/features/friends/person_card.dart';
import 'package:app/features/friends/friends_view.dart';
import 'package:app/features/friends/requests_view.dart';
import 'package:app/features/friends/sent_view.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:app/shared/widgets/small_pill_button.dart';
import 'package:app/shared/widgets/status_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/fake_auth_backend.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The Friends page (mini phases 2.11 and 2.12): the top bar, the way in and out, and
// what the page does with the backend: a spinner while it loads, the error with *Try
// again*, the friends, and the empty state. The places of the tabs, the search box
// and the rows are in `friends_view_test.dart`.

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend, {
  String location = AppRoutes.friends,
  bool? signedIn,
  bool settle = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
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

Future<ResponseBody> _serverIsOff(RequestOptions options) async {
  throw DioException.connectionError(
    requestOptions: options,
    reason: 'The server is off (a fake, for the test).',
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('the page', () {
    testWidgets('the top bar is 64 high: the arrow, the title Friends, and the '
        'profile button', (tester) async {
      await _open(tester, _backend());

      expect(
        tester.getRect(find.byType(AppTopBar)),
        const Rect.fromLTWH(0, 0, 390, 64),
      );
      expect(find.text('Friends'), findsOneWidget);
      expect(find.text('SALA DE MUSICA'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
      expect(find.byTooltip('Profile'), findsOneWidget);
    });

    testWidgets('it has no bottom bar (it covers the whole screen)', (
      tester,
    ) async {
      await _open(tester, _backend());

      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('the page scrolls, with the top bar staying at the top', (
      tester,
    ) async {
      final backend = _backend();
      backend.friendships = [
        for (var i = 0; i < 8; i++)
          friendshipRow(
            id: 'f$i',
            senderId: sampleUserId,
            senderName: 'Maya Lin',
            receiverId: 'u$i',
            receiverName: 'Friend $i',
          ),
      ];
      await _open(tester, backend);

      final before = tester.getTopLeft(find.byType(PersonRow).first).dy;
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byType(PersonRow).first).dy,
        lessThan(before),
      );
      expect(tester.getTopLeft(find.byType(AppTopBar)).dy, 0);
    });
  });

  group('the friends', () {
    testWidgets(
      'the friends of the backend, by name: the number is in the tab, '
      'and the other tabs are there',
      (tester) async {
        final backend = _backend();
        await _open(tester, backend);

        expect(backend.friendshipsCalls, 1);
        expect(find.byType(FriendsView), findsOneWidget);
        final names = [
          for (final row in tester.widgetList<PersonRow>(
            find.byType(PersonRow),
          ))
            row.name,
        ];
        expect(names, ['Bob Dylan', 'dina Lopez']);
        expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).labels, [
          'Friends 2',
          'Requests 1',
          'Sent',
          'Find people',
        ]);
        expect(
          tester.widget<Text>(find.text('Friends 2')).style!.color,
          AppColors.accentCyan,
        );
      },
    );

    testWidgets('the rows are where Figma puts them, and a person who has a '
        'picture address has the picture', (tester) async {
      await _open(tester, _backend());

      final rows = find.byType(PersonRow);
      expect(tester.getRect(rows.at(0)), const Rect.fromLTWH(20, 202, 350, 76));
      expect(tester.getRect(rows.at(1)), const Rect.fromLTWH(20, 290, 350, 76));
      final avatars = tester.widgetList<AppAvatar>(find.byType(AppAvatar));
      expect(avatars.first.image, isNull);
      expect(
        (avatars.last.image! as NetworkImage).url,
        'https://example.com/dina.png',
      );
    });

    testWidgets('the people who are waiting or who were refused are not '
        'shown', (tester) async {
      await _open(tester, _backend());

      expect(find.text('Cara Nel'), findsNothing);
      expect(find.text('Eve Hart'), findsNothing);
      expect(find.text('Maya Lin'), findsNothing);
    });

    testWidgets('no friend: the empty state, with the tab Friends 0 and no '
        'search box', (tester) async {
      final backend = _backend()..friendships = [];
      await _open(tester, backend);

      expect(find.byType(EmptyState), findsOneWidget);
      expect(find.text('No friends yet'), findsOneWidget);
      expect(find.text('Friends 0'), findsOneWidget);
      expect(find.byType(PersonRow), findsNothing);
      expect(find.text('Search friends'), findsNothing);
    });

    testWidgets('the search box finds a friend by a part of the name', (
      tester,
    ) async {
      await _open(tester, _backend());

      await tester.enterText(find.byType(TextField), 'DYL');
      await tester.pump();

      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(find.text('dina Lopez'), findsNothing);
    });

    testWidgets('the friends stay in memory: coming back shows them at once '
        '(no spinner) and reads them again quietly', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(_address(router), AppRoutes.profile);
      router.go(AppRoutes.friends);
      await tester.pump();

      // The list that is in memory is there before any answer.
      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('Bob Dylan'), findsOneWidget);
      // One read the first time, one quiet read when the page opened again: what the
      // other people did meanwhile (accepted, refused) shows without a restart.
      expect(backend.friendshipsCalls, 2);
    });
  });

  group('the tabs', () {
    Future<void> goTo(WidgetTester tester, String tab) async {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
    }

    testWidgets('Requests shows the people who asked, with the number of the '
        'tab', (tester) async {
      await _open(tester, _backend());

      await goTo(tester, 'Requests 1');

      expect(find.byType(RequestsView), findsOneWidget);
      expect(find.text('1 person wants to be your friend.'), findsOneWidget);
      expect(find.text('Cara Nel'), findsOneWidget);
      expect(find.text('Bob Dylan'), findsNothing);
      expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).selectedIndex, 1);
    });

    testWidgets('Accept: Cara is a friend at once (no new call), the tab '
        'Friends says 3 and Requests has no number', (tester) async {
      final backend = _backend();
      await _open(tester, backend);
      await goTo(tester, 'Requests 1');

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept'));
      await tester.pumpAndSettle();

      expect(backend.answers, ['accept f-3']);
      expect(find.text('Cara Nel'), findsNothing);
      expect(find.text('You have no friend requests.'), findsOneWidget);
      expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).labels, [
        'Friends 3',
        'Requests',
        'Sent',
        'Find people',
      ]);
      await goTo(tester, 'Friends 3');
      expect(find.text('Cara Nel'), findsOneWidget);
      expect(backend.friendshipsCalls, 1);
    });

    testWidgets('Reject: the request goes away and Cara is not a friend', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);
      await goTo(tester, 'Requests 1');

      await tester.tap(find.widgetWithText(SmallPillButton, 'Reject'));
      await tester.pumpAndSettle();

      expect(backend.answers, ['reject f-3']);
      expect(find.text('Cara Nel'), findsNothing);
      expect(find.text('Friends 2'), findsOneWidget);
    });

    testWidgets('a refusal of the backend: a snack bar with its sentence, the '
        'request stays', (tester) async {
      final backend = _backend()
        ..answerAnswer = (options) async => jsonAnswer(
          '{"error": "Only the recipient can accept a friend request."}',
          403,
        );
      await _open(tester, backend);
      await goTo(tester, 'Requests 1');

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.text('Only the recipient can accept a friend request.'),
        findsOneWidget,
      );
      expect(find.text('Cara Nel'), findsOneWidget);
    });

    testWidgets('Sent shows the requests that nobody answered, with the look '
        'of Requests', (tester) async {
      final backend = _backend();
      backend.friendships.add(
        friendshipRow(
          id: 'f-5',
          senderId: sampleUserId,
          senderName: 'Maya Lin',
          receiverId: 'u-finn',
          receiverName: 'Finn Hale',
          status: 'PENDING',
        ),
      );
      await _open(tester, backend);

      await goTo(tester, 'Sent');

      expect(find.byType(SentView), findsOneWidget);
      expect(find.text('1 person has not answered yet.'), findsOneWidget);
      expect(find.text('Finn Hale'), findsOneWidget);
      // The refused request of Eve is not shown: the sender is not told.
      expect(find.text('Eve Hart'), findsNothing);
      expect(find.byType(SmallPillButton), findsNothing);
    });

    testWidgets('the tabs go and come back with no new call to the backend', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend);

      await goTo(tester, 'Requests 1');
      await goTo(tester, 'Sent');
      await goTo(tester, 'Friends 2');

      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(backend.friendshipsCalls, 1);
    });

    testWidgets('Find people opens the search (its look and its calls are '
        'in the next group)', (tester) async {
      await _open(tester, _backend());

      await goTo(tester, 'Find people');

      expect(find.byType(FindPeopleView), findsOneWidget);
      expect(find.text('Bob Dylan'), findsNothing);
      expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).selectedIndex, 3);
    });
  });

  group('Find people (mini phase 2.15)', () {
    Future<void> openSearch(
      WidgetTester tester,
      FakeAuthBackend backend,
    ) async {
      await _open(tester, backend);
      await tester.tap(find.text('Find people'));
      await tester.pumpAndSettle();
    }

    /// Types in the box and waits for the search and its answer.
    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pumpAndSettle();
    }

    testWidgets('the box is empty and the backend is not asked', (
      tester,
    ) async {
      final backend = _backend();
      await openSearch(tester, backend);
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('Search for people by name or email.'), findsOneWidget);
      expect(backend.searches, isEmpty);
    });

    testWidgets('a search asks GET users/search/?q= and shows the people', (
      tester,
    ) async {
      final backend = _backend();
      await openSearch(tester, backend);

      await search(tester, 'finn');

      expect(backend.searches, ['finn']);
      expect(find.byType(PersonCard), findsOneWidget);
      expect(find.text('Finn Park'), findsOneWidget);
      expect(find.text('Late night selector'), findsOneWidget);
      expect(find.text('Deep House'), findsOneWidget);
      expect(find.text('Techno'), findsOneWidget);
      expect(find.text('Ambient'), findsNothing);
      expect(find.text('Add friend'), findsOneWidget);
    });

    testWidgets('Add friend: POST users/friendships/, the card says Request '
        'sent, the tab Sent shows the person, and nothing is loaded again', (
      tester,
    ) async {
      final backend = _backend();
      await openSearch(tester, backend);
      await search(tester, 'finn');

      await tester.tap(find.text('Add friend'));
      await tester.pumpAndSettle();

      expect(backend.requestsSent, ['u-finn']);
      expect(find.text('Request sent'), findsOneWidget);
      expect(find.text('Add friend'), findsNothing);
      await tester.tap(find.text('Sent'));
      await tester.pumpAndSettle();
      expect(find.text('2 people have not answered yet.'), findsNothing);
      expect(find.text('1 person has not answered yet.'), findsOneWidget);
      expect(find.text('Finn Park'), findsOneWidget);
      expect(backend.friendshipsCalls, 1);
    });

    testWidgets('each person shows how the user stands with them: Friends, '
        'Accept, Request declined, Add friend', (tester) async {
      final backend = _backend();
      await openSearch(tester, backend);

      // "a" is in the 5 names Bob Dylan, dina Lopez, Cara Nel, Eve Hart and
      // Finn Park (Gus Hill has no "a").
      await search(tester, 'a');

      expect(find.byType(PersonCard), findsNWidgets(5));
      expect(find.widgetWithText(StatusPill, 'Friends'), findsNWidgets(2));
      expect(find.widgetWithText(SmallPillButton, 'Accept'), findsOneWidget);
      // Eve refused the request of the user: the user is told, it is not "Request
      // sent" for ever (and there is no button: the backend refuses a second one).
      expect(find.text('Request sent'), findsNothing);
      expect(
        find.widgetWithText(StatusPill, 'Request declined'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(SmallPillButton, 'Add friend'),
        findsOneWidget,
      );
    });

    testWidgets('Accept on the card of a person who asked: POST accept, and '
        'the tab Friends says 3', (tester) async {
      final backend = _backend();
      await openSearch(tester, backend);
      await search(tester, 'cara');

      await tester.tap(find.widgetWithText(SmallPillButton, 'Accept'));
      await tester.pumpAndSettle();

      expect(backend.answers, ['accept f-3']);
      expect(find.widgetWithText(StatusPill, 'Friends'), findsOneWidget);
      expect(tester.widget<AppTabBar>(find.byType(AppTabBar)).labels, [
        'Friends 3',
        'Requests',
        'Sent',
        'Find people',
      ]);
    });

    testWidgets('the user is never in the results (the backend leaves them '
        'out)', (tester) async {
      final backend = _backend();
      await openSearch(tester, backend);

      await search(tester, 'maya');

      expect(backend.searches, ['maya']);
      expect(find.text('No people match your search.'), findsOneWidget);
      expect(find.byType(PersonCard), findsNothing);
    });

    testWidgets('the server is off: the banner, and Try again searches '
        'again', (tester) async {
      final backend = _backend();
      await openSearch(tester, backend);
      backend.searchAnswer = _serverIsOff;

      await search(tester, 'finn');

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(PersonCard), findsNothing);
      backend.searchAnswer = null;

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(backend.searches, ['finn', 'finn']);
      expect(find.byType(AppBanner), findsNothing);
      expect(find.text('Finn Park'), findsOneWidget);
    });

    testWidgets('the backend refuses the request: a snack bar, and the card '
        'still says Add friend', (tester) async {
      final backend = _backend();
      await openSearch(tester, backend);
      await search(tester, 'finn');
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

    testWidgets('the button of the empty state opens the search', (
      tester,
    ) async {
      final backend = _backend()..friendships = [];
      await _open(tester, backend);

      await tester.tap(
        find.descendant(
          of: find.byType(EmptyState),
          matching: find.text('Find people'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FindPeopleView), findsOneWidget);
      expect(find.text('No friends yet'), findsNothing);
    });

    testWidgets('leaving the tab and coming back gives an empty box', (
      tester,
    ) async {
      final backend = _backend();
      await openSearch(tester, backend);
      await search(tester, 'finn');

      await tester.tap(find.text('Friends 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Find people'));
      await tester.pumpAndSettle();

      expect(find.text('Finn Park'), findsNothing);
      expect(find.text('Search for people by name or email.'), findsOneWidget);
    });
  });

  group('while it loads', () {
    testWidgets('a cyan spinner under the top bar, and no tabs', (
      tester,
    ) async {
      final answer = Completer<void>();
      final backend = _backend()
        ..friendshipsAnswer = (options) async {
          await answer.future;
          return jsonAnswer('[]', 200);
        };
      await _open(tester, backend, settle: false);

      final spinner = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(spinner.color, AppColors.accentCyan);
      expect(spinner.semanticsLabel, 'Loading your friends');
      // 64 (the top bar) + 20 + 56, and the spinner is 36 wide, in the middle.
      final rect = tester.getRect(find.byType(CircularProgressIndicator));
      expect(rect.top, 140);
      expect(rect.center.dx, 195);
      expect(find.byType(AppTopBar), findsOneWidget);
      expect(find.byType(AppTabBar), findsNothing);
      expect(find.byType(AppBanner), findsNothing);

      answer.complete();
      await tester.pumpAndSettle();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(EmptyState), findsOneWidget);
    });
  });

  group('when it fails', () {
    testWidgets('the server is off: a banner with the sentence of the app and '
        'Try again, and no tabs', (tester) async {
      final backend = _backend()..friendshipsAnswer = _serverIsOff;
      await _open(tester, backend);

      final banner = tester.widget<AppBanner>(find.byType(AppBanner));
      expect(banner.kind, AppBannerKind.error);
      expect(
        banner.message,
        "Can't reach the server. Check your connection and the server address.",
      );
      expect(banner.linkLabel, 'Try again');
      expect(find.byType(AppTabBar), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('it does not try again by itself', (tester) async {
      final backend = _backend()..friendshipsAnswer = _serverIsOff;
      await _open(tester, backend);

      await tester.pump(const Duration(seconds: 10));

      expect(backend.friendshipsCalls, 1);
    });

    testWidgets('Try again: the spinner, then the friends when the server is '
        'back', (tester) async {
      var serverIsBack = false;
      final answer = Completer<void>();
      final backend = _backend()
        ..friendshipsAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          await answer.future;
          return jsonAnswer(jsonEncode(sampleFriendships()), 200);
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

      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(backend.friendshipsCalls, 2);
    });

    testWidgets('the profile fails too: Try again loads it, then the '
        'friends', (tester) async {
      var serverIsBack = false;
      final backend = _backend()
        ..profileAnswer = (options) async {
          if (!serverIsBack) return _serverIsOff(options);
          return jsonAnswer(jsonEncode(sampleProfile()), 200);
        };
      await _open(tester, backend);
      // The sentence of the app, not "Something went wrong".
      expect(
        tester.widget<AppBanner>(find.byType(AppBanner)).message,
        "Can't reach the server. Check your connection and the server address.",
      );

      serverIsBack = true;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text('Bob Dylan'), findsOneWidget);
    });

    testWidgets('a login that is dead (the renewal is refused too) sends the '
        'user to Welcome', (tester) async {
      final backend = _backend()
        ..validAccess = 'other-access'
        ..validRefresh = 'other-refresh';
      await _open(tester, backend, settle: false);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
    });
  });

  group('the way in and out', () {
    testWidgets('the arrow goes to the Profile tab', (tester) async {
      final router = await _open(tester, _backend());

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('the profile button goes to the Profile tab', (tester) async {
      final router = await _open(tester, _backend());

      await tester.tap(find.byTooltip('Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(_address(router), AppRoutes.profile);
    });

    testWidgets('a user who is not signed in cannot open it: Welcome', (
      tester,
    ) async {
      final backend = _backend();
      await _open(tester, backend, signedIn: false);

      expect(find.byType(FriendsPage), findsNothing);
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(backend.friendshipsCalls, 0);
    });

    testWidgets('the address is /profile/friends', (tester) async {
      final router = await _open(tester, _backend());

      expect(AppRoutes.friends, '/profile/friends');
      expect(_address(router), '/profile/friends');
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/features/friends/friends_page.dart';
import 'package:app/features/friends/friends_view.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/features/welcome/welcome_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/app_tab_bar.dart';
import 'package:app/shared/widgets/app_top_bar.dart';
import 'package:app/shared/widgets/empty_state.dart';
import 'package:app/shared/widgets/person_row.dart';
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
      expect(find.text('MUSIC ROOM'), findsOneWidget);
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
          'Requests',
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

    testWidgets('the friends stay in memory: leaving the page and coming '
        'back does not load them again', (tester) async {
      final backend = _backend();
      final router = await _open(tester, backend);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(_address(router), AppRoutes.profile);
      router.go(AppRoutes.friends);
      await tester.pumpAndSettle();

      expect(find.text('Bob Dylan'), findsOneWidget);
      expect(backend.friendshipsCalls, 1);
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

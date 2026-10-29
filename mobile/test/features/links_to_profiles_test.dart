import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/features/events/popular_event_card.dart';
import 'package:app/features/home/beacon_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/playlists/editor_header_card.dart';
import 'package:app/features/playlists/shared_playlist_card.dart';
import 'package:app/features/profile/profile_page.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/profile_link.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_location_service.dart';
import '../helpers/link_router.dart';
import '../helpers/load_fonts.dart';
import '../helpers/pump_app.dart';

// The names and the pictures of the hosts and the curators are links to their profile (mini
// phase 8.5): Home, Events, the live room, the Library and the editor of a playlist. The whole
// app and a fake backend are used, so the id goes from the answer of the backend to the card
// and to the router.

const _hanna = 'u-hanna';
const _photo = 'https://example.com/hanna.png';

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

/// The room of Hanna, a person who is not the user.
Map<String, Object?> _room({String id = 'e-1', String? avatar = _photo}) {
  return sampleEvent(
    id: id,
    title: 'Hanna Room',
    creator: _hanna,
    creatorName: 'Hanna Host',
    creatorAvatar: avatar,
  );
}

Future<GoRouter> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location,
) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  return pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 200),
  );
}

String _where(GoRouter router) {
  return router.routerDelegate.currentConfiguration.last.matchedLocation;
}

/// The cyan name inside the words of a [text] (the span that is the name), or `null`.
TextSpan? _nameSpan(WidgetTester tester, Finder text, String name) {
  final widget = tester.widget<Text>(text);
  final root = widget.textSpan;
  if (root is! TextSpan) return null;
  return root.children?.whereType<TextSpan>().firstWhere(
    (span) => span.text == name,
    orElse: () => const TextSpan(text: ''),
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('Home', () {
    testWidgets('the card of the live room: Hosted by, and the host is a link '
        'to their profile', (tester) async {
      final backend = _backend()..events = [_room()];
      final router = await _open(tester, backend, AppRoutes.home);

      final line = find.descendant(
        of: find.byType(BeaconCard),
        matching: find.text('Hosted by Hanna Host'),
      );
      expect(line, findsOneWidget);
      expect(
        _nameSpan(tester, line, 'Hanna Host')!.style!.color,
        isNot(const Color(0xFFBBC6CA)),
      );

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/$_hanna');
    });

    testWidgets('a room card: the picture of the host comes from the backend, '
        'and the picture and the name open the profile', (tester) async {
      final backend = _backend()..events = [_room()];
      final router = await _open(tester, backend, AppRoutes.home);
      final card = find.byType(HomeEventCard);
      final avatar = find.descendant(
        of: card,
        matching: find.byType(AppAvatar),
      );

      expect(
        (tester.widget<AppAvatar>(avatar.first).image! as NetworkImage).url,
        _photo,
      );

      await tester.tap(avatar.first);
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$_hanna');

      router.pop();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: card, matching: find.text('Hosted by Hanna Host')),
      );
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$_hanna');
    });

    testWidgets('a host without a picture shows the person, and is still a '
        'link', (tester) async {
      final backend = _backend()..events = [_room(avatar: null)];
      await _open(tester, backend, AppRoutes.home);

      final avatar = find.descendant(
        of: find.byType(HomeEventCard),
        matching: find.byType(AppAvatar),
      );
      expect(tester.widget<AppAvatar>(avatar.first).image, isNull);
      expect(
        find.descendant(
          of: find.byType(HomeEventCard),
          matching: find.byType(ProfileLink),
        ),
        findsWidgets,
      );
    });

    testWidgets('a room that the user hosts opens the Profile tab', (
      tester,
    ) async {
      // The seed event has the id of the user in the fake backend.
      final backend = _backend();
      final router = await _open(tester, backend, AppRoutes.home);

      await tester.tap(
        find.descendant(
          of: find.byType(BeaconCard),
          matching: find.text('Hosted by Alice Wonder'),
        ),
      );
      await tester.pumpAndSettle();

      expect(_where(router), AppRoutes.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
    });
  });

  group('Events', () {
    testWidgets('Popular Tonight: the name of the host is a link', (
      tester,
    ) async {
      final backend = _backend()..events = [_room()];
      final router = await _open(tester, backend, AppRoutes.events);

      final line = find.descendant(
        of: find.byType(PopularEventCard),
        matching: find.text('Hanna Host'),
      );
      expect(line, findsOneWidget);

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/$_hanna');
    });

    testWidgets('Live Near You: with Nearby on, the host of the card is a link '
        'and the picture is the photo', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      final backend = _backend()..events = [_room()];
      final router = await pumpApp(
        tester,
        location: AppRoutes.events,
        adapter: backend.adapter,
        settleTime: const Duration(milliseconds: 200),
        // *Nearby* reads the position; no test asks the real phone. This is the venue.
        overrides: [
          locationServiceProvider.overrideWithValue(
            FakeLocationService(const GeoPoint(48.8966, 2.3184)),
          ),
        ],
      );
      await tester.tap(
        find.descendant(
          of: find.byType(EventFilterBar),
          matching: find.text('Nearby'),
        ),
      );
      await tester.pumpAndSettle();
      final card = find.byType(LiveNearYouCard);
      expect(card, findsOneWidget);
      final avatar = find.descendant(
        of: card,
        matching: find.byType(AppAvatar),
      );
      expect(
        (tester.widget<AppAvatar>(avatar).image! as NetworkImage).url,
        _photo,
      );

      await tester.tap(find.text('Hanna Host hosting'));
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/$_hanna');
    });

    testWidgets('Your Invitations: the picture and the name of the person who '
        'invites are links', (tester) async {
      final backend = _backend()
        ..events = []
        ..invitations = [_room()];
      final router = await _open(tester, backend, AppRoutes.events);
      final card = find.byType(InvitationCard);

      expect(
        find.descendant(
          of: card,
          matching: find.text('Hanna Host invited you'),
        ),
        findsOneWidget,
      );
      final avatar = find.descendant(
        of: card,
        matching: find.byType(AppAvatar),
      );
      expect(
        (tester.widget<AppAvatar>(avatar).image! as NetworkImage).url,
        _photo,
      );

      await tester.tap(avatar);
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$_hanna');
      router.pop();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Hanna Host invited you'));
      await tester.pumpAndSettle();
      expect(_where(router), '/profile/$_hanna');
    });
  });

  group('the live room', () {
    testWidgets('Hosted by, and the host is a link', (tester) async {
      final backend = _backend()..events = [_room(id: 'e-room')];
      final router = await _open(
        tester,
        backend,
        AppRoutes.eventRoomFor('e-room'),
      );

      final name = find.descendant(
        of: find.byType(LiveRoomHeader),
        matching: find.text('Hanna Host'),
      );
      expect(name, findsOneWidget);
      expect(find.text('Hosted by'), findsOneWidget);

      await tester.tap(name);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/$_hanna');
    });
  });

  group('the Library and the editor', () {
    Map<String, Object?> shared() => samplePlaylist(
      id: 'p-1',
      title: 'Hanna Mix',
      creator: 'u-bob',
      creatorName: 'Bob Dylan',
      myRole: 'EDITOR',
    );

    testWidgets('a playlist that somebody shared: Curated by, and the curator '
        'is a link', (tester) async {
      final backend = _backend()..playlists = [shared()];
      final router = await _open(tester, backend, AppRoutes.playlists);
      // The cards of the playlists of other people are under the chip *Shared With You*.
      await tester.tap(find.text('Shared With You'));
      await tester.pumpAndSettle();

      final line = find.descendant(
        of: find.byType(SharedPlaylistCard),
        matching: find.textContaining('Curated by Bob Dylan'),
      );
      expect(line, findsOneWidget);
      // The name is cyan (a link); the words around it are the soft ones of the line.
      final pieces = (tester.widget<Text>(line).textSpan! as TextSpan).children!
          .cast<TextSpan>();
      expect(pieces[1].text, 'Bob Dylan');
      expect(pieces[1].style!.color, AppColors.accentCyan);

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/u-bob');
    });

    testWidgets('the editor: the line under the title is a link to the '
        'curator', (tester) async {
      final backend = _backend()..playlists = [shared()];
      final router = await _open(
        tester,
        backend,
        AppRoutes.playlistEditorFor('p-1'),
      );

      final line = find.descendant(
        of: find.byType(EditorHeaderCard),
        matching: find.textContaining('Curated by Bob Dylan'),
      );
      expect(line, findsOneWidget);
      final pieces = (tester.widget<Text>(line).textSpan! as TextSpan).children!
          .cast<TextSpan>();
      expect(pieces[1].text, 'Bob Dylan');
      expect(pieces[1].style!.color, AppColors.accentCyan);

      await tester.tap(line);
      await tester.pumpAndSettle();

      expect(_where(router), '/profile/u-bob');
    });
  });

  group(
    'Live Near You (the card alone: it needs the position of the phone)',
    () {
      testWidgets('the picture and the name of the host, with an id, open the '
          'profile', (tester) async {
        final router = await pumpWithRouter(
          tester,
          SingleChildScrollView(
            child: LiveNearYouCard(
              title: 'Hanna Room',
              hostName: 'Hanna Host',
              hostAvatar: const NetworkImage(_photo),
              hostId: _hanna,
            ),
          ),
        );
        final avatar = find.descendant(
          of: find.byType(LiveNearYouCard),
          matching: find.byType(AppAvatar),
        );
        expect(tester.getSize(avatar), const Size(24, 24));
        expect(
          (tester.widget<AppAvatar>(avatar).image! as NetworkImage).url,
          _photo,
        );

        await tester.tap(avatar);
        await tester.pumpAndSettle();
        expect(topLocation(router), '/profile/$_hanna');
        router.pop();
        await tester.pumpAndSettle();

        await tester.tap(find.text('Hanna Host hosting'));
        await tester.pumpAndSettle();
        expect(topLocation(router), '/profile/$_hanna');
      });

      testWidgets('without an id it is the plain line and a plain picture', (
        tester,
      ) async {
        final router = await pumpWithRouter(
          tester,
          const SingleChildScrollView(
            child: LiveNearYouCard(title: 'Hanna Room', hostName: 'Hanna Host'),
          ),
        );

        final line = tester.widget<Text>(find.text('Hanna Host hosting'));
        expect(line.textSpan, isNull);
        await tester.tap(find.text('Hanna Host hosting'));
        await tester.pumpAndSettle();
        expect(topLocation(router), '/');
        expect(
          find.descendant(
            of: find.byType(LiveNearYouCard),
            matching: find.byType(ProfileLink),
          ),
          findsNothing,
        );
      });
    },
  );
}

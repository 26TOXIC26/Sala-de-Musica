import 'package:app/app/router/app_routes.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/devices/delegate_row.dart';
import 'package:app/features/events/event_filter_bar.dart';
import 'package:app/features/events/invitation_card.dart';
import 'package:app/features/events/live_near_you_card.dart';
import 'package:app/features/home/home_event_card.dart';
import 'package:app/features/playlists/member_row.dart';
import 'package:app/shared/widgets/app_avatar.dart';
import 'package:app/shared/widgets/notification_bell_button.dart';
import 'package:app/shared/widgets/notifications_sheet.dart';
import 'package:app/shared/widgets/person_row.dart';
import 'package:app/shared/widgets/premium_ring.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_location_service.dart';
import '../helpers/load_fonts.dart';
import '../helpers/pump_app.dart';

// The ring of the primary color around the picture of a Premium account (bonus VI.3) is on the picture of
// that person wherever it is: Home, Events, the Friends tab, the Members page of a playlist and the
// devices. The whole app and a fake backend are used, so the yes or no goes from the answer of the
// backend to the card and to the picture. A Free person has no ring, and the sizes do not change.

const _hanna = 'u-hanna';

FakeAuthBackend _backend() {
  return FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
}

Map<String, Object?> _room({required bool premium}) {
  return sampleEvent(
    id: 'e-1',
    title: 'Hanna Room',
    creator: _hanna,
    creatorName: 'Hanna Host',
    creatorPremium: premium,
  );
}

Future<void> _open(
  WidgetTester tester,
  FakeAuthBackend backend,
  String location, {
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settleTime: const Duration(milliseconds: 200),
    overrides: overrides,
  );
}

Finder _ringsIn(Finder parent) =>
    find.descendant(of: parent, matching: find.byType(PremiumRing));

void main() {
  setUpAll(loadAppFonts);

  group('Home', () {
    testWidgets('the host of a room who is Premium has the ring', (
      tester,
    ) async {
      await _open(
        tester,
        _backend()..events = [_room(premium: true)],
        AppRoutes.home,
      );

      final card = find.byType(HomeEventCard);
      expect(_ringsIn(card), findsOneWidget);
      expect(
        tester
            .widget<AppAvatar>(
              find.descendant(of: card, matching: find.byType(AppAvatar)).first,
            )
            .premium,
        isTrue,
      );
    });

    testWidgets('the host of a room who is Free has none', (tester) async {
      await _open(
        tester,
        _backend()..events = [_room(premium: false)],
        AppRoutes.home,
      );

      expect(_ringsIn(find.byType(HomeEventCard)), findsNothing);
    });
  });

  group('Events', () {
    testWidgets('the person who invites, when Premium, has the ring', (
      tester,
    ) async {
      final backend = _backend()
        ..events = []
        ..invitations = [_room(premium: true)];
      await _open(tester, backend, AppRoutes.events);

      expect(_ringsIn(find.byType(InvitationCard)), findsOneWidget);
    });

    testWidgets('the person who invites, when Free, has none', (tester) async {
      final backend = _backend()
        ..events = []
        ..invitations = [_room(premium: false)];
      await _open(tester, backend, AppRoutes.events);

      expect(find.byType(InvitationCard), findsOneWidget);
      expect(_ringsIn(find.byType(InvitationCard)), findsNothing);
    });

    testWidgets('Live Near You: the host who is Premium has the ring', (
      tester,
    ) async {
      final backend = _backend()..events = [_room(premium: true)];
      await _open(
        tester,
        backend,
        AppRoutes.events,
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

      expect(find.byType(LiveNearYouCard), findsOneWidget);
      expect(_ringsIn(find.byType(LiveNearYouCard)), findsOneWidget);
    });
  });

  group('the Friends tab', () {
    testWidgets('only the friend who is Premium has the ring', (tester) async {
      final backend = _backend()
        ..friendships = [
          friendshipRow(
            id: 'f1',
            senderId: sampleUserId,
            senderName: 'Maya Lin',
            receiverId: 'u-paid',
            receiverName: 'Paid Friend',
            receiverPremium: true,
          ),
          friendshipRow(
            id: 'f2',
            senderId: 'u-free',
            senderName: 'Free Friend',
            receiverId: sampleUserId,
            receiverName: 'Maya Lin',
          ),
          friendshipRow(
            id: 'f3',
            senderId: 'u-paid-two',
            senderName: 'Paid Sender',
            receiverId: sampleUserId,
            receiverName: 'Maya Lin',
            senderPremium: true,
          ),
        ];
      await _open(tester, backend, AppRoutes.friends);

      Finder row(String name) =>
          find.ancestor(of: find.text(name), matching: find.byType(PersonRow));
      expect(_ringsIn(row('Paid Friend')), findsOneWidget);
      expect(_ringsIn(row('Paid Sender')), findsOneWidget);
      expect(row('Free Friend'), findsOneWidget);
      expect(_ringsIn(row('Free Friend')), findsNothing);
    });
  });

  group('the notifications', () {
    testWidgets(
      'a friend request: only the person who is Premium has the ring',
      (tester) async {
        final backend = _backend()
          ..friendships = [
            friendshipRow(
              id: 'f-paid',
              senderId: 'u-paid',
              senderName: 'Paid Person',
              receiverId: sampleUserId,
              receiverName: 'Maya Lin',
              status: 'PENDING',
              senderPremium: true,
            ),
            friendshipRow(
              id: 'f-free',
              senderId: 'u-free',
              senderName: 'Free Person',
              receiverId: sampleUserId,
              receiverName: 'Maya Lin',
              status: 'PENDING',
            ),
          ];
        await _open(tester, backend, AppRoutes.home);

        await tester.tap(find.byType(NotificationBellButton));
        await tester.pumpAndSettle();

        Finder card(String name) => find.ancestor(
          of: find.text(name),
          matching: find.byWidgetPredicate(
            (widget) => widget.runtimeType.toString() == '_FriendRequestCard',
          ),
        );
        expect(find.byType(NotificationsSheet), findsOneWidget);
        expect(_ringsIn(card('Paid Person')), findsOneWidget);
        expect(card('Free Person'), findsOneWidget);
        expect(_ringsIn(card('Free Person')), findsNothing);
      },
    );
  });

  group('the Members page of a playlist', () {
    testWidgets('only the member who is Premium has the ring', (tester) async {
      final backend = _backend();
      final me = '${backend.profile['id']}';
      backend
        ..playlists = [
          samplePlaylist(
            id: 'p-1',
            title: 'Mix',
            creator: me,
            creatorName: 'Maya Lin',
            myRole: 'OWNER',
            members: 3,
          ),
        ]
        ..playlistMembers = {
          'p-1': [
            samplePlaylistMember(
              id: 'row-me',
              user: me,
              userName: 'Maya Lin',
              role: 'OWNER',
            ),
            samplePlaylistMember(
              id: 'row-sara',
              user: 'u-sara',
              userName: 'Sara Chen',
              role: 'EDITOR',
              premium: true,
            ),
            samplePlaylistMember(
              id: 'row-julian',
              user: 'u-julian',
              userName: 'Julian K.',
              role: 'VIEWER',
            ),
          ],
        };
      await _open(tester, backend, '/playlists/p-1/members');

      Finder row(String name) => find.ancestor(
        of: find.textContaining(name),
        matching: find.byType(MemberRow),
      );
      expect(_ringsIn(row('Sara Chen')), findsOneWidget);
      expect(row('Julian K.'), findsOneWidget);
      expect(_ringsIn(row('Julian K.')), findsNothing);
      expect(_ringsIn(row('Maya Lin')), findsNothing);
    });
  });

  group('the devices', () {
    testWidgets(
      'only the friend who controls a device and is Premium has the ring',
      (tester) async {
        final backend = _backend()
          ..devices = [
            deviceRow(
              id: 'd-sonos',
              name: 'Living Room Sonos',
              delegations: [
                delegationRow('u-bob', 'Bob Dylan', 'FULL', premium: true),
                delegationRow('u-cara', 'Cara Free', 'PLAYBACK'),
              ],
            ),
          ];
        await _open(tester, backend, AppRoutes.devices);

        Finder row(String name) => find.ancestor(
          of: find.textContaining(name),
          matching: find.byType(DelegateRow),
        );
        expect(_ringsIn(row('Bob Dylan')), findsOneWidget);
        expect(row('Cara Free'), findsOneWidget);
        expect(_ringsIn(row('Cara Free')), findsNothing);
      },
    );
  });
}

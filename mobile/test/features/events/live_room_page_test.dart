import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:app/features/events/live_room_reconnecting_pill.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
import 'package:app/features/events/live_room_toast.dart';
import 'package:app/features/events/live_room_top_bar.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_location_service.dart';
import '../../helpers/fake_room_socket.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The live room page (mini phases 4.13 and 4.14). The numbers come from the Figma frame
// "Live Room Session & Live Voting" (`1:1355`), 390 wide. Since 4.14 the page loads the
// room and its queue (`GET events/{id}/` and `GET events/{id}/queue/`).

const _seedId = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

/// Sunday 25 October 2026, 8:30 PM.
final _now = DateTime(2026, 10, 25, 20, 30);

class _Room {
  _Room(this.router, this.backend);

  final GoRouter router;
  final FakeAuthBackend backend;
}

Future<_Room> _open(
  WidgetTester tester, {
  String location = '/events/$_seedId',
  Size size = const Size(390, 1400),
  void Function(FakeAuthBackend backend)? setUp,
  bool settle = true,
  FakeLocationService? fakeLocation,
  FakeRoomSockets? sockets,
  FakeWait? wait,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final backend = FakeAuthBackend()
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken;
  setUp?.call(backend);
  final router = await pumpApp(
    tester,
    location: location,
    adapter: backend.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
    overrides: [
      clockProvider.overrideWithValue(() => _now),
      locationServiceProvider.overrideWithValue(
        fakeLocation ?? FakeLocationService(const GeoPoint(48.8966, 2.3184)),
      ),
    ],
    roomSockets: sockets,
    roomWait: wait,
  );
  return _Room(router, backend);
}

String _where(GoRouter router) =>
    router.routerDelegate.currentConfiguration.last.matchedLocation;

void main() {
  setUpAll(loadAppFonts);

  group('the address', () {
    testWidgets('/events/<id> opens the live room, with the id', (
      tester,
    ) async {
      await _open(tester);

      final page = tester.widget<LiveRoomPage>(find.byType(LiveRoomPage));
      expect(page.eventId, _seedId);
    });

    testWidgets('it is not a tab: there is no bottom bar', (tester) async {
      await _open(tester);

      expect(find.byType(AppBottomBar), findsNothing);
    });

    testWidgets('/events is still the Events tab', (tester) async {
      await _open(tester, location: AppRoutes.events);

      expect(find.byType(EventsPage), findsOneWidget);
      expect(find.byType(LiveRoomPage), findsNothing);
    });

    testWidgets(
      '/events/create is still Create Room, not a room with the id create',
      (tester) async {
        await _open(tester, location: AppRoutes.createRoom);

        expect(find.byType(CreateRoomPage), findsOneWidget);
        expect(find.byType(LiveRoomPage), findsNothing);
      },
    );

    testWidgets(
      '/events/create/review is still the review (it goes back to the form: '
      'the draft is empty)',
      (tester) async {
        await _open(tester, location: AppRoutes.createRoomReview);

        expect(find.byType(LiveRoomPage), findsNothing);
        expect(find.byType(CreateRoomPage), findsOneWidget);
      },
    );
  });

  group('the room that is loaded', () {
    testWidgets(
      'asks the room and its queue, once each, with the token of the user',
      (tester) async {
        final room = await _open(tester);

        expect(room.backend.roomCalls, 1);
        expect(room.backend.queueCalls, 1);
        expect(
          room.backend.log,
          containsAll([
            'GET events/$_seedId/ Bearer test-access-token',
            'GET events/$_seedId/queue/ Bearer test-access-token',
          ]),
        );
      },
    );

    testWidgets(
      'shows the seed room: the title, the host, public, the chip and the '
      'voting line',
      (tester) async {
        await _open(tester);

        for (final text in [
          'LIVE ROOM',
          '42 School Rooftop Party',
          'Alice Wonder',
          'Public Room',
          'Voting active',
          'Suggest a track',
          'Up Next',
          'Democratic Queue',
          'Top voted plays next',
          'Live Room Session',
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
      },
    );

    testWidgets('shows the three songs of the queue, the highest score first', (
      tester,
    ) async {
      await _open(tester);

      final rows = find.byType(LiveRoomTrackRow);
      expect(rows, findsNWidgets(3));
      expect(
        [
          for (var i = 0; i < 3; i++)
            tester.widget<LiveRoomTrackRow>(rows.at(i)).track.title,
        ],
        [
          'Harder, Better, Faster, Stronger',
          'One More Time',
          'Around the World',
        ],
      );
      expect(
        [
          for (var i = 0; i < 3; i++)
            tester.widget<LiveRoomTrackRow>(rows.at(i)).track.votes,
        ],
        [15, 12, 7],
      );
      expect(
        [
          for (var i = 0; i < 3; i++)
            tester.widget<LiveRoomTrackRow>(rows.at(i)).rank,
        ],
        [1, 2, 3],
      );
    });

    testWidgets(
      'the big card shows the song with the most votes, and the first row '
      'has the tag NEXT',
      (tester) async {
        await _open(tester);

        final card = tester.widget<LiveRoomNowCard>(
          find.byType(LiveRoomNowCard),
        );
        expect(card.title, 'Harder, Better, Faster, Stronger');
        expect(card.artist, 'Daft Punk');
        expect(find.text('NEXT'), findsOneWidget);
      },
    );

    testWidgets('no vote of mine: no vote button is cyan', (tester) async {
      await _open(tester);

      final rows = tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      );
      expect(rows.map((row) => row.track.isMine), [false, false, false]);
    });

    testWidgets('a song that I voted for has its vote button cyan', (
      tester,
    ) async {
      await _open(
        tester,
        setUp: (backend) => backend.queues[_seedId] = [
          sampleQueueRow(myVote: 1),
          sampleQueueRow(id: 'b', title: 'Second', score: 3, myVote: -1),
          sampleQueueRow(id: 'c', title: 'Third', score: 1),
        ],
      );

      final rows = tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      );
      expect(rows.map((row) => row.track.isMine), [true, false, false]);
      final selected = find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.properties.selected == true,
      );
      expect(selected, findsOneWidget);
    });

    testWidgets(
      'a cover that cannot be loaded shows the music note, and nothing '
      'breaks',
      (tester) async {
        await _open(
          tester,
          setUp: (backend) => backend.queues[_seedId] = [
            sampleQueueRow(art: 'https://example.invalid/cover.jpg'),
          ],
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(LiveRoomTrackRow), findsOneWidget);
      },
    );

    testWidgets(
      'a room with no song: the card is not there, and the list says No '
      'songs yet',
      (tester) async {
        await _open(tester, setUp: (backend) => backend.queues[_seedId] = []);

        expect(find.byType(LiveRoomNowCard), findsNothing);
        expect(find.byType(LiveRoomTrackRow), findsNothing);
        expect(find.text('No songs yet'), findsOneWidget);
        expect(find.text('Suggest the first one.'), findsOneWidget);
        expect(find.byType(LiveRoomSuggestButton), findsOneWidget);
      },
    );

    testWidgets('a private room says Private Room', (tester) async {
      await _open(
        tester,
        setUp: (backend) => backend.events = [sampleEvent(isPublic: false)],
      );

      expect(find.text('Private Room'), findsOneWidget);
    });

    testWidgets('a room that starts in 30 minutes is UPCOMING and says when', (
      tester,
    ) async {
      await _open(
        tester,
        setUp: (backend) => backend.events = [
          sampleEvent(
            windowStart: DateTime(2026, 10, 25, 21).toUtc().toIso8601String(),
            windowEnd: DateTime(2026, 10, 26, 2).toUtc().toIso8601String(),
          ),
        ],
      );

      expect(find.text('UPCOMING'), findsOneWidget);
      expect(find.text('Starts in 30m'), findsOneWidget);
      expect(find.text('LIVE ROOM'), findsNothing);
    });

    testWidgets('a room that is over is ENDED and the voting is closed', (
      tester,
    ) async {
      await _open(
        tester,
        setUp: (backend) => backend.events = [
          sampleEvent(
            windowStart: DateTime(2026, 10, 24, 20).toUtc().toIso8601String(),
            windowEnd: DateTime(2026, 10, 25, 1).toUtc().toIso8601String(),
          ),
        ],
      );

      expect(find.text('ENDED'), findsOneWidget);
      expect(find.text('Voting closed'), findsOneWidget);
    });
  });

  group('while it loads, and when it fails', () {
    testWidgets(
      'a cyan spinner while the room is on its way, and nothing else of the '
      'room',
      (tester) async {
        final answer = Completer<ResponseBody>();
        await _open(
          tester,
          settle: false,
          setUp: (backend) => backend.roomAnswer = (options) => answer.future,
        );
        await tester.pump(const Duration(milliseconds: 50));

        final spinner = tester.widget<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        );
        expect(spinner.semanticsLabel, 'Loading room');
        expect(find.byType(LiveRoomHeader), findsNothing);
        expect(find.byType(LiveRoomTopBar), findsOneWidget);

        answer.complete(jsonAnswer(jsonEncode(sampleEvent()), 200));
        await tester.pumpAndSettle();
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(LiveRoomHeader), findsOneWidget);
      },
    );

    testWidgets(
      'a server that is off: the banner with the sentence and Try again',
      (tester) async {
        await _open(
          tester,
          setUp: (backend) => backend.roomAnswer = (options) async =>
              throw DioException.connectionError(
                requestOptions: options,
                reason: 'The server is off (a fake, for the test).',
              ),
        );

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(banner.kind, AppBannerKind.error);
        expect(
          banner.message,
          "Can't reach the server. Check your connection and the server address.",
        );
        expect(banner.linkLabel, 'Try again');
        expect(find.byType(LiveRoomHeader), findsNothing);
      },
    );

    testWidgets('a queue that fails is a problem too', (tester) async {
      await _open(
        tester,
        setUp: (backend) =>
            backend.queueAnswer = (options) async =>
                jsonAnswer('{"detail": "Server error."}', 500),
      );

      expect(find.byType(AppBanner), findsOneWidget);
      expect(find.byType(LiveRoomHeader), findsNothing);
    });

    testWidgets(
      'a room that does not exist, or that is private: the 404 sentence',
      (tester) async {
        await _open(tester, location: '/events/no-such-room');

        final banner = tester.widget<AppBanner>(find.byType(AppBanner));
        expect(
          banner.message,
          'This room does not exist, or it is private and you are not invited.',
        );
      },
    );

    testWidgets('Try again loads the room again: the spinner, then the room', (
      tester,
    ) async {
      var fail = true;
      final room = await _open(
        tester,
        setUp: (backend) => backend.roomAnswer = (options) async {
          if (fail) return jsonAnswer('{"detail": "Server error."}', 500);
          return jsonAnswer(jsonEncode(sampleEvent()), 200);
        },
      );
      expect(find.byType(AppBanner), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.byType(AppBanner), findsNothing);
      expect(find.byType(LiveRoomHeader), findsOneWidget);
      expect(room.backend.roomCalls, 2);
      expect(room.backend.queueCalls, 2);
    });

    testWidgets('the bar and its arrow are there in every state', (
      tester,
    ) async {
      await _open(tester, location: '/events/no-such-room');

      expect(find.byType(LiveRoomTopBar), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
    });

    testWidgets(
      'the room is loaded again each time that the page opens (the votes '
      'are fresh)',
      (tester) async {
        final room = await _open(tester, location: AppRoutes.events);
        room.router.push('/events/$_seedId');
        await tester.pumpAndSettle();
        expect(room.backend.queueCalls, 1);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        room.router.push('/events/$_seedId');
        await tester.pumpAndSettle();

        expect(room.backend.queueCalls, 2);
        expect(room.backend.roomCalls, 2);
      },
    );
  });

  group('the page', () {
    testWidgets(
      'has the blocks in the order of Figma: the bar, the header, the big '
      'card, the button, the queue',
      (tester) async {
        await _open(tester);

        final bar = tester.getRect(find.byType(LiveRoomTopBar));
        final header = tester.getRect(find.byType(LiveRoomHeader));
        final card = tester.getRect(find.byType(LiveRoomNowCard));
        final button = tester.getRect(find.byType(LiveRoomSuggestButton));
        final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
        expect(bar.top, 0);
        expect(header.top, greaterThan(bar.bottom));
        expect(card.top, greaterThan(header.bottom));
        expect(button.top, greaterThan(card.bottom));
        expect(heading.top, greaterThan(button.bottom));
      },
    );

    testWidgets('the header starts 16 under the bar, with 20 on the sides', (
      tester,
    ) async {
      await _open(tester);

      final header = tester.getRect(find.byType(LiveRoomHeader));
      expect(header.left, 20);
      expect(header.width, 350);
      expect(header.top, 64 + 16);
    });

    testWidgets(
      'the big card is 16 under the header, the button 24 under the card, '
      'the queue 24 under the button; all with 20 on the sides',
      (tester) async {
        await _open(tester);

        final header = tester.getRect(find.byType(LiveRoomHeader));
        final card = tester.getRect(find.byType(LiveRoomNowCard));
        final button = tester.getRect(find.byType(LiveRoomSuggestButton));
        final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
        expect(card.top - header.bottom, 16);
        expect(button.top - card.bottom, 24);
        expect(heading.top - button.bottom, 24);
        for (final rect in [header, card, button, heading]) {
          expect(rect.left, 20);
          expect(rect.width, 350);
        }
      },
    );

    testWidgets('the rows are 12 under the heading, 8 apart, 64 high', (
      tester,
    ) async {
      await _open(tester);

      final heading = tester.getRect(find.byType(LiveRoomQueueHeading));
      final rows = find.byType(LiveRoomTrackRow);
      final first = tester.getRect(rows.at(0));
      final second = tester.getRect(rows.at(1));
      final third = tester.getRect(rows.at(2));
      expect(first.top - heading.bottom, 12);
      expect(first.height, 64);
      expect(second.top - first.bottom, 8);
      expect(third.top - second.bottom, 8);
      expect(first.width, 350);
    });

    testWidgets('the page ends 32 under the last row', (tester) async {
      await _open(tester, size: const Size(390, 700));

      await tester.drag(find.byType(LiveRoomNowCard), const Offset(0, -5000));
      await tester.pumpAndSettle();

      final last = tester.getRect(find.byType(LiveRoomTrackRow).last);
      final scroll = tester.getRect(find.byType(SingleChildScrollView));
      expect(scroll.bottom - last.bottom, 32);
    });

    testWidgets('it scrolls under the bar, which stays at the top', (
      tester,
    ) async {
      await _open(tester, size: const Size(390, 700));
      final before = tester.getRect(find.byType(LiveRoomHeader)).top;

      await tester.drag(find.byType(LiveRoomNowCard), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(LiveRoomHeader)).top, before - 200);
      expect(tester.getRect(find.byType(LiveRoomTopBar)).top, 0);
    });

    testWidgets('the bar covers the whole width from the left edge', (
      tester,
    ) async {
      await _open(tester);

      final bar = tester.getRect(find.byType(LiveRoomTopBar));
      expect(bar.left, 0);
      expect(bar.width, 390);
    });

    testWidgets('nothing is drawn for what the backend does not have', (
      tester,
    ) async {
      await _open(tester);

      for (final word in [
        'listening',
        'just voted',
        'ON AIR',
        'Suggest Skip',
        'LIVE SYNC',
        'Crossfade',
        'Marcus',
        'votes in last',
        'Queued by',
        'Suggested by',
      ]) {
        expect(find.textContaining(word), findsNothing, reason: word);
      }
    });
  });

  group('the arrow of the bar', () {
    testWidgets('goes back to the page that opened the room', (tester) async {
      final room = await _open(tester, location: AppRoutes.createRoom);
      room.router.push('/events/$_seedId');
      await tester.pumpAndSettle();
      expect(find.byType(LiveRoomPage), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRoomPage), findsNothing);
      expect(find.byType(CreateRoomPage), findsOneWidget);
    });

    testWidgets(
      'goes to the Events tab when the room was opened by its address',
      (tester) async {
        final room = await _open(tester);

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();

        expect(find.byType(EventsPage), findsOneWidget);
        expect(_where(room.router), AppRoutes.events);
      },
    );
  });

  testWidgets(
    'the helper of the problems: a 404 has its own sentence, the others '
    'keep theirs',
    (tester) async {
      expect(
        LiveRoomPage.problemText(
          DioException(
            requestOptions: RequestOptions(),
            response: Response<Object?>(
              requestOptions: RequestOptions(),
              statusCode: 404,
              data: const {'detail': 'No EventRoom matches the given query.'},
            ),
            type: DioExceptionType.badResponse,
          ),
        ),
        'This room does not exist, or it is private and you are not invited.',
      );
      expect(
        LiveRoomPage.problemText(
          DioException(
            requestOptions: RequestOptions(),
            response: Response<Object?>(
              requestOptions: RequestOptions(),
              statusCode: 403,
              data: const {'detail': 'No.'},
            ),
            type: DioExceptionType.badResponse,
          ),
        ),
        'No.',
      );
      expect(cardPage(const SizedBox()), isA<Widget>());
      expect(ProviderScope, isNotNull);
    },
  );

  group('more checks from the break run (4.14)', () {
    testWidgets('the spinner is in the middle of the space under the bar', (
      tester,
    ) async {
      final answer = Completer<ResponseBody>();
      await _open(
        tester,
        settle: false,
        setUp: (backend) => backend.roomAnswer = (options) => answer.future,
      );
      await tester.pump(const Duration(milliseconds: 50));

      final spinner = tester.getCenter(find.byType(CircularProgressIndicator));
      expect(spinner.dx, 195);
      expect(spinner.dy, 64 + (1400 - 64) / 2);
      answer.complete(jsonAnswer(jsonEncode(sampleEvent()), 200));
      await tester.pumpAndSettle();
    });

    testWidgets('the banner is 16 under the bar, with 20 on the sides', (
      tester,
    ) async {
      await _open(tester, location: '/events/no-such-room');

      final banner = tester.getRect(find.byType(AppBanner));
      expect(banner.left, 20);
      expect(banner.width, 350);
      expect(banner.top, 64 + 16);
    });

    testWidgets('the empty queue has its icon', (tester) async {
      await _open(tester, setUp: (backend) => backend.queues[_seedId] = []);

      expect(iconNamed('list_music_16.svg'), findsOneWidget);
    });
  });

  group('the vote buttons (4.15)', () {
    const second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';

    List<int> shownScores(WidgetTester tester) => [
      for (final row in tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      ))
        row.track.votes,
    ];

    testWidgets(
      'a tap on a vote button adds 1 at once and the button is mine',
      (tester) async {
        final room = await _open(tester);

        await tester.tap(find.text('12'));
        await tester.pumpAndSettle();

        expect(shownScores(tester), [15, 13, 7]);
        expect(find.text('13'), findsOneWidget);
        expect(room.backend.votes.single['row'], second);
        expect(
          tester
              .widget<LiveRoomTrackRow>(find.byType(LiveRoomTrackRow).at(1))
              .track
              .isMine,
          isTrue,
        );
      },
    );

    testWidgets('a second tap takes the vote back', (tester) async {
      await _open(tester);

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('13'));
      await tester.pumpAndSettle();

      expect(shownScores(tester), [15, 12, 7]);
      expect(
        tester
            .widget<LiveRoomTrackRow>(find.byType(LiveRoomTrackRow).at(1))
            .track
            .isMine,
        isFalse,
      );
    });

    testWidgets(
      'the vote button of the first row is the vote of the big card too: '
      'its song comes first',
      (tester) async {
        await _open(tester);

        await tester.tap(find.text('7'));
        await tester.pumpAndSettle();

        expect(shownScores(tester), [15, 12, 8]);
      },
    );

    testWidgets(
      'a song that passes the one above goes up: the rows, the tag NEXT and '
      'the big card follow',
      (tester) async {
        await _open(
          tester,
          setUp: (backend) => backend.queues[_seedId] = [
            sampleQueueRow(
              id: 'a',
              title: 'Alpha',
              score: 5,
              addedAt: '2026-10-18T10:00:00Z',
            ),
            sampleQueueRow(
              id: 'b',
              title: 'Beta',
              score: 5,
              addedAt: '2026-10-18T10:05:00Z',
            ),
          ],
        );
        expect(
          tester.widget<LiveRoomNowCard>(find.byType(LiveRoomNowCard)).title,
          'Alpha',
        );

        await tester.tap(find.text('5').last);
        await tester.pumpAndSettle();

        final rows = tester.widgetList<LiveRoomTrackRow>(
          find.byType(LiveRoomTrackRow),
        );
        expect(rows.map((row) => row.track.title), ['Beta', 'Alpha']);
        expect(
          tester.widget<LiveRoomNowCard>(find.byType(LiveRoomNowCard)).title,
          'Beta',
        );
        // The tag NEXT is on the first row.
        expect(
          tester.getRect(find.text('NEXT')).top,
          lessThan(tester.getRect(find.text('Alpha')).top),
        );
      },
    );

    testWidgets('a vote that the backend refuses: the song goes back, and its sentence '
        'shows under the bar', (tester) async {
      await _open(
        tester,
        setUp: (backend) => backend.voteAnswer = (options) async => jsonAnswer(
          '{"error": "Voting is only permitted between 20:00 and 23:00."}',
          403,
        ),
      );

      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(shownScores(tester), [15, 12, 7]);
      expect(
        find.text('Voting is only permitted between 20:00 and 23:00.'),
        findsOneWidget,
      );
      expect(find.byType(LiveRoomToast), findsOneWidget);
      await tester.pump(LiveRoomPage.toastTime);
      await tester.pumpAndSettle();
    });

    testWidgets(
      'the message is under the bar, in the middle, 8 under it, with 20 on '
      'each side at most',
      (tester) async {
        await _open(
          tester,
          setUp: (backend) =>
              backend.voteAnswer = (options) async =>
                  jsonAnswer('{"error": "Nope."}', 403),
        );

        await tester.tap(find.text('12'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        final toast = tester.getRect(find.byType(LiveRoomToast));
        expect(toast.top, 64 + 8);
        expect(toast.center.dx, 195);
        // The bar is over it.
        expect(find.byType(LiveRoomTopBar), findsOneWidget);
        await tester.pump(LiveRoomPage.toastTime);
        await tester.pumpAndSettle();
      },
    );

    testWidgets('the message goes away after 5 seconds', (tester) async {
      await _open(
        tester,
        setUp: (backend) =>
            backend.voteAnswer = (options) async =>
                jsonAnswer('{"error": "Nope."}', 403),
      );
      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(LiveRoomToast), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(LiveRoomToast), findsOneWidget);
      await tester.pump(const Duration(seconds: 1, milliseconds: 100));

      expect(find.byType(LiveRoomToast), findsNothing);
    });

    testWidgets('a tap on the message closes it', (tester) async {
      await _open(
        tester,
        setUp: (backend) =>
            backend.voteAnswer = (options) async =>
                jsonAnswer('{"error": "Nope."}', 403),
      );
      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.text('Nope.'));
      await tester.pump();

      expect(find.byType(LiveRoomToast), findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('a new message takes the place of the old one, and the time starts '
        'again', (tester) async {
      var count = 0;
      await _open(
        tester,
        setUp: (backend) =>
            backend.voteAnswer = (options) async =>
                jsonAnswer('{"error": "Problem ${++count}."}', 403),
      );
      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Problem 1.'), findsOneWidget);

      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('12'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Problem 1.'), findsNothing);
      expect(find.text('Problem 2.'), findsOneWidget);
      // 3 seconds after the first one: the second one still has its 5 seconds.
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('Problem 2.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(LiveRoomToast), findsNothing);
    });

    testWidgets('a vote that works shows no message', (tester) async {
      await _open(tester);

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();

      expect(find.byType(LiveRoomToast), findsNothing);
    });

    testWidgets(
      'a server that is off: its sentence shows, the song goes back',
      (tester) async {
        await _open(
          tester,
          setUp: (backend) => backend.voteAnswer = (options) async =>
              throw DioException.connectionError(
                requestOptions: options,
                reason: 'The server is off (a fake, for the test).',
              ),
        );

        await tester.tap(find.text('12'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text(
            "Can't reach the server. Check your connection and the server address.",
          ),
          findsOneWidget,
        );
        expect(shownScores(tester), [15, 12, 7]);
        await tester.pump(LiveRoomPage.toastTime);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'a room with the location license: the position goes with the vote',
      (tester) async {
        final location = FakeLocationService(const GeoPoint(48.8976, 2.3184));
        final room = await _open(
          tester,
          fakeLocation: location,
          setUp: (backend) => backend.events = [
            sampleEvent(requiresGeoTimeLicense: true, radius: 300),
          ],
        );

        await tester.tap(find.text('12'));
        await tester.pumpAndSettle();

        expect(location.calls, 1);
        expect(room.backend.votes.single['latitude'], 48.8976);
        expect(shownScores(tester), [15, 13, 7]);
      },
    );

    testWidgets(
      'outside the radius: the message of the backend with the distance, and '
      'the song goes back',
      (tester) async {
        await _open(
          tester,
          fakeLocation: FakeLocationService(const GeoPoint(48.9066, 2.3184)),
          setUp: (backend) => backend.events = [
            sampleEvent(requiresGeoTimeLicense: true, radius: 50),
          ],
        );

        await tester.tap(find.text('12'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.textContaining('You are outside the event perimeter ('),
          findsOneWidget,
        );
        expect(find.textContaining('max allowed 50m'), findsOneWidget);
        expect(shownScores(tester), [15, 12, 7]);
        await tester.pump(LiveRoomPage.toastTime);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'the user says no to the location: its sentence shows and no vote is '
      'sent',
      (tester) async {
        final room = await _open(
          tester,
          fakeLocation: FakeLocationService(
            const LocationException(LocationProblem.denied),
          ),
          setUp: (backend) =>
              backend.events = [sampleEvent(requiresGeoTimeLicense: true)],
        );

        await tester.tap(find.text('12'));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));

        expect(
          find.text('This needs your location. Allow it and try again.'),
          findsOneWidget,
        );
        expect(room.backend.votes, isEmpty);
        await tester.pump(LiveRoomPage.toastTime);
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'the page is closed while the vote is on its way: nothing breaks',
      (tester) async {
        final answer = Completer<ResponseBody>();
        final room = await _open(
          tester,
          setUp: (backend) => backend.voteAnswer = (options) => answer.future,
        );
        room.router.push('/events/$_seedId');
        await tester.pumpAndSettle();
        await tester.tap(find.text('12').last);
        await tester.pump(const Duration(milliseconds: 100));

        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        answer.complete(jsonAnswer('{"error": "Late."}', 403));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'the vote buttons keep their sentence for a screen reader after a vote',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester);

        await tester.tap(find.text('12'));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel('Vote for One More Time, currently 13 votes'),
          findsOneWidget,
        );
        handle.dispose();
      },
    );
  });

  group('real time (4.16)', () {
    const second = '804baef8-ed1e-4836-a5bd-7f51afa55ecc';

    List<String> shownTitles(WidgetTester tester) => [
      for (final row in tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      ))
        row.track.title,
    ];

    List<int> shownScores(WidgetTester tester) => [
      for (final row in tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      ))
        row.track.votes,
    ];

    /// The room is open and its socket is accepted.
    Future<(_Room, FakeRoomSockets, FakeWait)> live(
      WidgetTester tester, {
      void Function(FakeAuthBackend backend)? setUp,
    }) async {
      final sockets = FakeRoomSockets();
      final wait = FakeWait();
      final room = await _open(
        tester,
        setUp: setUp,
        sockets: sockets,
        wait: wait,
      );
      sockets.last.open();
      await tester.pump();
      return (room, sockets, wait);
    }

    String message(List<Map<String, Object?>> rows) =>
        jsonEncode({'type': 'QUEUE_UPDATED', 'queue': rows});

    testWidgets('the page opens the socket of its room', (tester) async {
      final sockets = FakeRoomSockets();
      await _open(tester, sockets: sockets);

      expect(sockets.sockets, hasLength(1));
      expect(sockets.last.address.path, '/ws/events/$_seedId/');
      expect(sockets.last.address.queryParameters, {
        'token': fakeLogin.accessToken,
      });
    });

    testWidgets('no pill while the socket opens, and none when it is open', (
      tester,
    ) async {
      final sockets = FakeRoomSockets();
      await _open(tester, sockets: sockets);
      expect(find.byType(LiveRoomReconnectingPill), findsNothing);

      sockets.last.open();
      await tester.pump();

      expect(find.byType(LiveRoomReconnectingPill), findsNothing);
    });

    testWidgets('a room that cannot be loaded has no socket and no pill', (
      tester,
    ) async {
      final sockets = FakeRoomSockets();
      await _open(
        tester,
        location: '/events/unknown-room-id',
        sockets: sockets,
      );

      expect(sockets.sockets, isEmpty);
      expect(find.byType(LiveRoomReconnectingPill), findsNothing);
      expect(find.byType(AppBanner), findsOneWidget);
    });

    testWidgets('a new queue from the socket changes the page by itself', (
      tester,
    ) async {
      final (_, sockets, _) = await live(tester);
      expect(shownTitles(tester), [
        'Harder, Better, Faster, Stronger',
        'One More Time',
        'Around the World',
      ]);

      sockets.last.receive(
        message([
          sampleQueueRow(),
          sampleQueueRow(id: second, title: 'One More Time', score: 40),
          sampleQueueRow(
            id: 'e22ca825-aff9-4d9f-8457-e8a2df094e8a',
            title: 'Around the World',
            score: 7,
          ),
        ]),
      );
      await tester.pump();
      await tester.pump();

      expect(shownTitles(tester), [
        'One More Time',
        'Harder, Better, Faster, Stronger',
        'Around the World',
      ]);
      expect(shownScores(tester), [40, 15, 7]);
      // The big card shows the new first song, and NEXT is on its row.
      expect(
        tester.widget<LiveRoomNowCard>(find.byType(LiveRoomNowCard)).title,
        'One More Time',
      );
    });

    testWidgets('a song that somebody suggested appears in the list', (
      tester,
    ) async {
      final (_, sockets, _) = await live(tester);

      sockets.last.receive(
        message([
          ...seedQueue(),
          sampleQueueRow(id: 'zzz', title: 'Fresh Song', score: 0),
        ]),
      );
      await tester.pump();
      await tester.pump();

      expect(shownTitles(tester).last, 'Fresh Song');
      expect(find.byType(LiveRoomTrackRow), findsNWidgets(4));
    });

    testWidgets('my own vote stays mine when the queue comes by the socket', (
      tester,
    ) async {
      final (_, sockets, _) = await live(tester);
      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<LiveRoomTrackRow>(find.byType(LiveRoomTrackRow).at(1))
            .track
            .isMine,
        isTrue,
      );

      // Somebody else voted too: the socket says 14 and nothing about my vote.
      sockets.last.receive(
        message([
          sampleQueueRow(),
          sampleQueueRow(id: second, title: 'One More Time', score: 14),
          sampleQueueRow(
            id: 'e22ca825-aff9-4d9f-8457-e8a2df094e8a',
            title: 'Around the World',
            score: 7,
          ),
        ]),
      );
      await tester.pump();
      await tester.pump();

      final row = tester.widget<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow).at(1),
      );
      expect(row.track.votes, 14);
      expect(row.track.isMine, isTrue);
    });

    testWidgets(
      'a lost socket shows the pill under the bar, in the middle; the room '
      'stays',
      (tester) async {
        final (_, sockets, _) = await live(tester);

        sockets.last.lose();
        await tester.pump();
        await tester.pump();

        final pill = find.byType(LiveRoomReconnectingPill);
        expect(pill, findsOneWidget);
        // 64 for the bar, then 8.
        expect(tester.getTopLeft(pill).dy, 64 + 8);
        expect(tester.getCenter(pill).dx, 195);
        expect(tester.getSize(pill), const Size(166, 36));
        expect(find.byType(LiveRoomTrackRow), findsNWidgets(3));
        expect(find.text('Reconnecting…'), findsOneWidget);
      },
    );

    testWidgets('a socket that is refused shows the pill too', (tester) async {
      final sockets = FakeRoomSockets();
      await _open(tester, sockets: sockets);

      sockets.last.refuse();
      await tester.pump();
      await tester.pump();

      expect(find.byType(LiveRoomReconnectingPill), findsOneWidget);
    });

    testWidgets(
      'the pill goes away when the socket is open again, and what was missed '
      'is there',
      (tester) async {
        final (room, sockets, wait) = await live(tester);
        sockets.last.lose();
        await tester.pump();
        await tester.pump();
        expect(find.byType(LiveRoomReconnectingPill), findsOneWidget);
        // While it was lost somebody gave 30 votes to the second song.
        room.backend.queues[_seedId] = [
          sampleQueueRow(id: second, title: 'One More Time', score: 42),
          sampleQueueRow(),
        ];

        wait.finish(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(sockets.sockets, hasLength(2));
        expect(find.byType(LiveRoomReconnectingPill), findsOneWidget);
        sockets.last.open();
        await tester.pump();

        expect(find.byType(LiveRoomReconnectingPill), findsNothing);
        expect(shownTitles(tester), [
          'One More Time',
          'Harder, Better, Faster, Stronger',
        ]);
        expect(shownScores(tester), [42, 15]);
      },
    );

    testWidgets('the pill is above the message, 8 apart', (tester) async {
      final (_, sockets, _) = await live(
        tester,
        setUp: (backend) => backend.voteAnswer = (options) async => jsonAnswer(
          '{"error": "You are outside the event perimeter (120m away, max allowed 50m)."}',
          403,
        ),
      );
      sockets.last.lose();
      await tester.pump();
      await tester.pump();

      await tester.tap(find.text('12'));
      // `pumpAndSettle` would wait for ever: the loader of the pill turns all the time.
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      final pill = tester.getRect(find.byType(LiveRoomReconnectingPill));
      final toast = tester.getRect(find.byType(LiveRoomToast));
      expect(pill.top, 72);
      expect(toast.top, pill.bottom + 8);
      expect(toast.center.dx, 195);
      await tester.pump(LiveRoomPage.toastTime);
    });

    testWidgets(
      'the pill and the message take only their own room: the page below stays '
      'free',
      (tester) async {
        final (_, sockets, _) = await live(tester);
        sockets.last.lose();
        await tester.pump();
        await tester.pump();

        final column = find.ancestor(
          of: find.byType(LiveRoomReconnectingPill),
          matching: find.byType(Column),
        );
        expect(tester.getSize(column.first).height, 36);
      },
    );

    testWidgets('a message alone is where it was: 8 under the bar', (
      tester,
    ) async {
      final (_, _, _) = await live(
        tester,
        setUp: (backend) => backend.voteAnswer = (options) async => jsonAnswer(
          '{"error": "You are outside the event perimeter (120m away, max allowed 50m)."}',
          403,
        ),
      );

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();

      expect(tester.getRect(find.byType(LiveRoomToast)).top, 72);
      expect(find.byType(LiveRoomReconnectingPill), findsNothing);
      await tester.pump(LiveRoomPage.toastTime);
    });

    testWidgets('the socket is closed when the page is closed', (tester) async {
      final (room, sockets, _) = await live(tester);

      room.router.go(AppRoutes.events);
      await tester.pumpAndSettle();

      expect(sockets.last.closed, isTrue);
    });
  });

  group('suggest a track (4.17)', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text('Suggest a track'));
      await tester.pumpAndSettle();
    }

    Future<void> search(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      // The search waits 400 ms after the last key.
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    /// A tap on the page above the sheet (the dark part) closes it.
    Future<void> closeSheet(WidgetTester tester) async {
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
    }

    List<String> shownTitles(WidgetTester tester) => [
      for (final row in tester.widgetList<LiveRoomTrackRow>(
        find.byType(LiveRoomTrackRow),
      ))
        row.track.title,
    ];

    testWidgets(
      'a tap on the button opens the search with this room as the target',
      (tester) async {
        await _open(tester);
        expect(find.text('Add a track'), findsNothing);

        await openSheet(tester);

        expect(find.text('Add a track'), findsOneWidget);
        expect(find.text('Adding to: 42 School Rooftop Party'), findsOneWidget);
      },
    );

    testWidgets(
      'a song that is chosen goes to the backend and joins the list of the page',
      (tester) async {
        final room = await _open(tester);
        await openSheet(tester);
        await search(tester, 'get lucky');

        await tester.tap(find.text('Add').first);
        await tester.pumpAndSettle();

        expect(find.text('Added'), findsOneWidget);
        expect(room.backend.suggestions.single['track_id'], '1');
        expect(room.backend.suggestions.single['title'], 'Get Lucky');
        expect(room.backend.suggestions.single['event'], _seedId);
        await closeSheet(tester);
        expect(find.text('Add a track'), findsNothing);
        expect(shownTitles(tester), [
          'Harder, Better, Faster, Stronger',
          'One More Time',
          'Around the World',
          'Get Lucky',
        ]);
        expect(find.byType(LiveRoomTrackRow), findsNWidgets(4));
      },
    );

    testWidgets('the songs that are in the queue already show as added', (
      tester,
    ) async {
      await _open(
        tester,
        setUp: (backend) => backend.tracks = [
          trackRow(id: '657515', title: 'Around the World'),
          trackRow(id: '999', title: 'Brand New Song'),
        ],
      );
      await openSheet(tester);

      await search(tester, 'o');

      expect(find.text('Added'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);
    });

    testWidgets('a song that somebody suggested a moment ago: the warning banner, and its '
        'link closes the sheet', (tester) async {
      final room = await _open(
        tester,
        setUp: (backend) =>
            backend.tracks = [trackRow(id: '4242', title: 'Late Song')],
      );
      await openSheet(tester);
      await search(tester, 'late');
      // While the sheet is open somebody else adds the same song.
      room.backend.queues[_seedId]!.add(
        sampleQueueRow(id: 'row-x', trackId: '4242', title: 'Late Song'),
      );

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();

      expect(
        find.text(
          'This track is already in the queue. You can upvote it instead.',
        ),
        findsOneWidget,
      );
      expect(find.text('Go to the queue'), findsOneWidget);
      // Nothing was added to the list of the page by this phone.
      await tester.tap(find.text('Go to the queue'));
      await tester.pumpAndSettle();
      expect(find.text('Add a track'), findsNothing);
      expect(find.byType(LiveRoomTrackRow), findsNWidgets(3));
    });

    testWidgets(
      'a refusal of the backend is told in the sheet, and nothing is added',
      (tester) async {
        final room = await _open(
          tester,
          setUp: (backend) => backend.suggestAnswer = (options) async =>
              jsonAnswer(
                '{"error": "This event is private. You need an invitation."}',
                403,
              ),
        );
        await openSheet(tester);
        await search(tester, 'get lucky');

        await tester.tap(find.text('Add').first);
        await tester.pumpAndSettle();

        expect(
          find.text('This event is private. You need an invitation.'),
          findsOneWidget,
        );
        expect(find.text('Add'), findsWidgets);
        await closeSheet(tester);
        expect(find.byType(LiveRoomTrackRow), findsNWidgets(3));
        expect(room.backend.suggestions, hasLength(1));
      },
    );

    testWidgets('there is no search before the room is loaded', (tester) async {
      await _open(tester, location: '/events/unknown-room-id');

      expect(find.text('Suggest a track'), findsNothing);
      expect(find.text('Add a track'), findsNothing);
    });

    testWidgets('a room with no song: the first song makes the list', (
      tester,
    ) async {
      await _open(tester, setUp: (backend) => backend.queues[_seedId] = []);
      expect(find.text('No songs yet'), findsOneWidget);
      await openSheet(tester);
      await search(tester, 'get lucky');

      await tester.tap(find.text('Add').first);
      await tester.pumpAndSettle();
      await closeSheet(tester);

      expect(find.text('No songs yet'), findsNothing);
      expect(shownTitles(tester), ['Get Lucky']);
    });
  });
}

import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/app/theme/app_colors.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/core/location/location_service.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/invite_friend_row.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/app/music_room_app.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/data/track.dart';
import 'package:app/shared/widgets/live_badge.dart';
import 'package:app/shared/widgets/mini_player.dart';
import 'package:app/features/events/live_room_invite_button.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:app/shared/widgets/reconnecting_pill.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
import 'package:app/features/events/live_room_toast.dart';
import 'package:app/shared/widgets/app_banner.dart';
import 'package:app/shared/widgets/app_bottom_sheet.dart';
import 'package:app/shared/widgets/app_bottom_bar.dart';
import 'package:app/shared/widgets/back_top_bar.dart';
import 'package:app/shared/widgets/primary_button.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../../helpers/events_card_helpers.dart';
import '../../helpers/fake_audio_engine.dart';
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
  FakeAudioEngine? engine,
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
    audioEngine: engine,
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
        expect(find.byType(BackTopBar), findsOneWidget);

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

      expect(find.byType(BackTopBar), findsOneWidget);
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

        final bar = tester.getRect(find.byType(BackTopBar));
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
      expect(tester.getRect(find.byType(BackTopBar)).top, 0);
    });

    testWidgets('the bar covers the whole width from the left edge', (
      tester,
    ) async {
      await _open(tester);

      final bar = tester.getRect(find.byType(BackTopBar));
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
        expect(find.byType(BackTopBar), findsOneWidget);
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
      expect(find.byType(ReconnectingPill), findsNothing);

      sockets.last.open();
      await tester.pump();

      expect(find.byType(ReconnectingPill), findsNothing);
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
      expect(find.byType(ReconnectingPill), findsNothing);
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

        final pill = find.byType(ReconnectingPill);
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

      expect(find.byType(ReconnectingPill), findsOneWidget);
    });

    testWidgets(
      'the pill goes away when the socket is open again, and what was missed '
      'is there',
      (tester) async {
        final (room, sockets, wait) = await live(tester);
        sockets.last.lose();
        await tester.pump();
        await tester.pump();
        expect(find.byType(ReconnectingPill), findsOneWidget);
        // While it was lost somebody gave 30 votes to the second song.
        room.backend.queues[_seedId] = [
          sampleQueueRow(id: second, title: 'One More Time', score: 42),
          sampleQueueRow(),
        ];

        wait.finish(const Duration(seconds: 1));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(sockets.sockets, hasLength(2));
        expect(find.byType(ReconnectingPill), findsOneWidget);
        sockets.last.open();
        await tester.pump();

        expect(find.byType(ReconnectingPill), findsNothing);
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

      final pill = tester.getRect(find.byType(ReconnectingPill));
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

        // The pill is drawn by the layer of the app (6.5); the room keeps only its
        // place (36 high) above where a message would be.
        expect(
          tester.getSize(find.byType(ReconnectingPill)),
          const Size(166, 36),
        );
        final place = find.descendant(
          of: find.byType(LiveRoomPage),
          matching: find.byWidgetPredicate(
            (widget) =>
                widget is SizedBox &&
                widget.height == 36 &&
                widget.width == null &&
                widget.child == null,
          ),
        );
        expect(place, findsOneWidget);
        final column = find.ancestor(of: place, matching: find.byType(Column));
        expect(tester.getSize(column.first).height, 36);
        expect(
          tester.getTopLeft(place).dy,
          tester.getTopLeft(find.byType(ReconnectingPill)).dy,
        );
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
      expect(find.byType(ReconnectingPill), findsNothing);
      await tester.pump(LiveRoomPage.toastTime);
    });

    testWidgets('the socket is closed when the page is closed', (tester) async {
      final (room, sockets, _) = await live(tester);

      room.router.go(AppRoutes.events);
      await tester.pumpAndSettle();

      expect(sockets.last.closed, isTrue);
    });

    testWidgets(
      'the page is closed while the link is lost: the pill of the app goes away (6.5)',
      (tester) async {
        final (room, sockets, _) = await live(tester);
        sockets.last.lose();
        await tester.pump();
        await tester.pump();
        expect(find.byType(ReconnectingPill), findsOneWidget);

        room.router.go(AppRoutes.events);
        await tester.pumpAndSettle();

        expect(find.byType(ReconnectingPill), findsNothing);
      },
    );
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

  group('invite friends (4.18)', () {
    const meId = '68b53d36-6477-48ac-b1c1-5bd535e9d10d';

    /// A room that the user hosts and that needs invitations (private by default).
    Future<_Room> openHost(
      WidgetTester tester, {
      bool isPublic = false,
      bool inviteLicense = false,
      String creator = meId,
      Size size = const Size(390, 1400),
      void Function(FakeAuthBackend backend)? setUp,
    }) {
      return _open(
        tester,
        size: size,
        setUp: (backend) {
          backend.events = [
            sampleEvent(
              isPublic: isPublic,
              requiresInviteLicense: inviteLicense,
              creator: creator,
            ),
          ];
          setUp?.call(backend);
        },
      );
    }

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.text('Invite'));
      await tester.pumpAndSettle();
    }

    /// A tap on the page above the sheet (the dark part) closes it.
    Future<void> closeSheet(WidgetTester tester) async {
      await tester.tapAt(const Offset(195, 20));
      await tester.pumpAndSettle();
    }

    Color dotColor(WidgetTester tester) {
      final dot = find.descendant(
        of: find.byType(LiveRoomToast),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      return (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration)
          .color!;
    }

    List<bool> checks(WidgetTester tester) => [
      for (final row in tester.widgetList<InviteFriendRow>(
        find.byType(InviteFriendRow),
      ))
        row.selected,
    ];

    testWidgets('the host of a private room sees the button Invite', (
      tester,
    ) async {
      await openHost(tester);

      expect(find.byType(LiveRoomInviteButton), findsOneWidget);
      expect(find.text('Invite'), findsOneWidget);
    });

    testWidgets(
      'the host of a public room where only invited people vote sees it too',
      (tester) async {
        await openHost(tester, isPublic: true, inviteLicense: true);

        expect(find.byType(LiveRoomInviteButton), findsOneWidget);
      },
    );

    testWidgets(
      'the host of an open public room does not: nobody needs an invitation',
      (tester) async {
        await openHost(tester, isPublic: true);

        expect(find.byType(LiveRoomInviteButton), findsNothing);
      },
    );

    testWidgets(
      'a guest of a private room does not (the backend would refuse)',
      (tester) async {
        await openHost(tester, creator: 'somebody-else');

        expect(find.byType(LiveRoomInviteButton), findsNothing);
        expect(find.text('Suggest a track'), findsOneWidget);
      },
    );

    testWidgets(
      'Suggest a track is 212.33 wide, 8 from Invite, which is 129.67 wide',
      (tester) async {
        await openHost(tester);

        final suggest = tester.getRect(find.byType(LiveRoomSuggestButton));
        final invite = tester.getRect(find.byType(LiveRoomInviteButton));
        expect(suggest.left, 20);
        expect(suggest.width, closeTo(212.3333, 0.001));
        expect(suggest.height, 48);
        expect(invite.left, closeTo(suggest.right + 8, 0.001));
        expect(invite.width, closeTo(129.6667, 0.001));
        expect(invite.height, 48);
        expect(invite.right, closeTo(370, 0.001));
        expect(invite.top, suggest.top);
      },
    );

    testWidgets('without Invite, Suggest a track takes the whole width', (
      tester,
    ) async {
      await _open(tester);

      expect(tester.getRect(find.byType(LiveRoomSuggestButton)).width, 350);
    });

    testWidgets(
      'a tap opens the sheet Invite friends with the friends and the sentence of a private room',
      (tester) async {
        await openHost(tester);

        await openSheet(tester);

        expect(find.text('Invite friends'), findsOneWidget);
        expect(
          find.text(
            'Only invited friends can see and vote in this private room.',
          ),
          findsOneWidget,
        );
        expect(find.text('Bob Dylan'), findsOneWidget);
        expect(find.text('dina Lopez'), findsOneWidget);
        expect(find.text('Send invites'), findsOneWidget);
        expect(find.text('Select the friends to invite.'), findsOneWidget);
      },
    );

    testWidgets('a public room with the invite license has its own sentence', (
      tester,
    ) async {
      await openHost(tester, isPublic: true, inviteLicense: true);

      await openSheet(tester);

      expect(
        find.text('Only invited friends can vote in this room.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'a tap on a friend chooses them, a second tap takes it back; the button counts',
      (tester) async {
        await openHost(tester);
        await openSheet(tester);

        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();
        expect(checks(tester), [true, false]);
        expect(find.text('1 selected'), findsOneWidget);
        expect(find.text('Send invites (1)'), findsOneWidget);

        await tester.tap(find.text('dina Lopez'));
        await tester.pump();
        expect(checks(tester), [true, true]);
        expect(find.text('2 selected'), findsOneWidget);
        expect(find.text('Send invites (2)'), findsOneWidget);

        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();
        expect(checks(tester), [false, true]);
        expect(find.text('Send invites (1)'), findsOneWidget);
      },
    );

    testWidgets(
      'Send invites asks the backend for each friend, in the order of the taps, closes the sheet and says how many',
      (tester) async {
        final room = await openHost(tester);
        await openSheet(tester);
        await tester.tap(find.text('dina Lopez'));
        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();

        await tester.tap(find.text('Send invites (2)'));
        await tester.pumpAndSettle();

        expect(room.backend.invites, [
          {'user_id': 'u-dina', 'event': _seedId},
          {'user_id': 'u-bob', 'event': _seedId},
        ]);
        expect(
          room.backend.log,
          contains('POST events/$_seedId/invite/ Bearer test-access-token'),
        );
        expect(find.text('Invite friends'), findsNothing);
        expect(find.text('Invited 2 friends.'), findsOneWidget);
        expect(dotColor(tester), AppColors.accentCyan);
        await tester.pump(LiveRoomPage.toastTime);
        expect(find.byType(LiveRoomToast), findsNothing);
      },
    );

    testWidgets('one friend: Invited 1 friend.', (tester) async {
      await openHost(tester);
      await openSheet(tester);
      await tester.tap(find.text('Bob Dylan'));
      await tester.pump();

      await tester.tap(find.text('Send invites (1)'));
      await tester.pumpAndSettle();

      expect(find.text('Invited 1 friend.'), findsOneWidget);
      await tester.pump(LiveRoomPage.toastTime);
    });

    testWidgets(
      'while the invitations are sent the button shows a spinner and the rows wait',
      (tester) async {
        final held = Completer<ResponseBody>();
        final room = await openHost(
          tester,
          setUp: (backend) => backend.inviteAnswer = (options) => held.future,
        );
        await openSheet(tester);
        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();

        await tester.tap(find.text('Send invites (1)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
          isTrue,
        );
        // A tap on another friend, or a second tap on the button, does nothing now.
        await tester.tap(find.text('dina Lopez'));
        await tester.pump();
        expect(checks(tester), [true, false]);
        await tester.tap(find.byType(PrimaryButton), warnIfMissed: false);
        await tester.pump();
        expect(room.backend.invites, hasLength(1));

        held.complete(jsonAnswer('{"message": "ok"}', 200));
        await tester.pumpAndSettle();
        expect(find.text('Invited 1 friend.'), findsOneWidget);
        await tester.pump(LiveRoomPage.toastTime);
      },
    );

    testWidgets(
      'a refusal of the backend is told in a red banner, the choices stay, and a new try works',
      (tester) async {
        final room = await openHost(
          tester,
          setUp: (backend) => backend.inviteAnswer = (options) async =>
              jsonAnswer(
                '{"error": "Only the event host can send invites."}',
                403,
              ),
        );
        await openSheet(tester);
        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();

        await tester.tap(find.text('Send invites (1)'));
        await tester.pumpAndSettle();

        expect(
          find.text('Only the event host can send invites.'),
          findsOneWidget,
        );
        expect(find.text('Invite friends'), findsOneWidget);
        expect(checks(tester), [true, false]);
        expect(find.text('Send invites (1)'), findsOneWidget);
        expect(
          tester.widget<PrimaryButton>(find.byType(PrimaryButton)).isLoading,
          isFalse,
        );
        expect(find.byType(LiveRoomToast), findsNothing);

        // A tap on a friend takes the banner away; the backend says yes now.
        room.backend.inviteAnswer = null;
        await tester.tap(find.text('dina Lopez'));
        await tester.pump();
        expect(
          find.text('Only the event host can send invites.'),
          findsNothing,
        );
        await tester.tap(find.text('Send invites (2)'));
        await tester.pumpAndSettle();

        expect(find.text('Invited 2 friends.'), findsOneWidget);
        await tester.pump(LiveRoomPage.toastTime);
      },
    );

    testWidgets(
      'when the second invitation fails the first stays sent, the sentence shows, and the same button sends again without harm',
      (tester) async {
        var calls = 0;
        final room = await openHost(
          tester,
          setUp: (backend) => backend.inviteAnswer = (options) async {
            calls++;
            return calls == 2
                ? jsonAnswer('{}', 500)
                : jsonAnswer('{"message": "ok"}', 200);
          },
        );
        await openSheet(tester);
        await tester.tap(find.text('Bob Dylan'));
        await tester.tap(find.text('dina Lopez'));
        await tester.pump();

        await tester.tap(find.text('Send invites (2)'));
        await tester.pumpAndSettle();

        expect(room.backend.invites.map((i) => i['user_id']), [
          'u-bob',
          'u-dina',
        ]);
        expect(find.textContaining('The server has a problem'), findsOneWidget);
        expect(find.text('Invite friends'), findsOneWidget);
        expect(checks(tester), [true, true]);

        await tester.tap(find.text('Send invites (2)'));
        await tester.pumpAndSettle();

        expect(room.backend.invites.map((i) => i['user_id']), [
          'u-bob',
          'u-dina',
          'u-bob',
          'u-dina',
        ]);
        expect(find.text('Invited 2 friends.'), findsOneWidget);
        await tester.pump(LiveRoomPage.toastTime);
      },
    );

    testWidgets('a sheet that is closed with no invitation leaves no message', (
      tester,
    ) async {
      final room = await openHost(tester);
      await openSheet(tester);
      await tester.tap(find.text('Bob Dylan'));
      await tester.pump();

      await closeSheet(tester);

      expect(find.text('Invite friends'), findsNothing);
      expect(room.backend.invites, isEmpty);
      expect(find.byType(LiveRoomToast), findsNothing);
    });

    testWidgets(
      'the search hides the rows, and a friend that was chosen stays chosen and counted',
      (tester) async {
        await openHost(tester);
        await openSheet(tester);
        await tester.tap(find.text('Bob Dylan'));
        await tester.pump();

        await tester.enterText(find.byType(TextField), 'DINA');
        await tester.pump();
        expect(find.text('dina Lopez'), findsOneWidget);
        expect(find.text('Bob Dylan'), findsNothing);
        expect(find.text('1 selected'), findsOneWidget);

        await tester.enterText(find.byType(TextField), '  ');
        await tester.pump();
        expect(find.byType(InviteFriendRow), findsNWidgets(2));
        expect(checks(tester), [true, false]);
      },
    );

    testWidgets('a search that finds nobody says so, with the text', (
      tester,
    ) async {
      await openHost(tester);
      await openSheet(tester);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump();

      expect(find.text('No friends found'), findsOneWidget);
      expect(find.text('Nobody has “zzz” in their name.'), findsOneWidget);
      expect(find.byType(InviteFriendRow), findsNothing);
    });

    testWidgets(
      'a user with no friend: No friends yet, and the button does nothing',
      (tester) async {
        final room = await openHost(
          tester,
          setUp: (backend) => backend.friendships = [],
        );
        await openSheet(tester);

        expect(find.text('No friends yet'), findsOneWidget);
        await tester.tap(find.text('Send invites'));
        await tester.pump();
        expect(room.backend.invites, isEmpty);
      },
    );

    testWidgets(
      'friends that cannot be loaded: the banner, and Try again loads them',
      (tester) async {
        final room = await openHost(
          tester,
          setUp: (backend) =>
              backend.friendshipsAnswer = (options) async =>
                  jsonAnswer('{}', 500),
        );
        await openSheet(tester);

        expect(find.textContaining('The server has a problem'), findsOneWidget);
        expect(find.byType(InviteFriendRow), findsNothing);

        room.backend.friendshipsAnswer = null;
        await tester.tap(find.text('Try again'));
        await tester.pumpAndSettle();

        expect(find.text('Bob Dylan'), findsOneWidget);
        expect(find.textContaining('The server has a problem'), findsNothing);
      },
    );

    testWidgets('while the friends load there is a spinner', (tester) async {
      final held = Completer<ResponseBody>();
      await openHost(
        tester,
        setUp: (backend) =>
            backend.friendshipsAnswer = (options) => held.future,
      );

      await tester.tap(find.text('Invite'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.bySemanticsLabel('Loading friends'), findsOneWidget);
      held.complete(jsonAnswer(jsonEncode(sampleFriendships()), 200));
      await tester.pumpAndSettle();
      expect(find.text('Bob Dylan'), findsOneWidget);
    });

    testWidgets(
      'with many friends the list scrolls and the button stays on the screen',
      (tester) async {
        await openHost(
          tester,
          size: const Size(390, 760),
          setUp: (backend) => backend.friendships = [
            for (var i = 0; i < 14; i++)
              friendshipRow(
                id: 'f-$i',
                senderId: meId,
                senderName: 'Maya Lin',
                receiverId: 'u-$i',
                receiverName: 'Friend ${i.toString().padLeft(2, '0')}',
              ),
          ],
        );
        await tester.tap(find.text('Invite'));
        await tester.pumpAndSettle();
        final button = find.byType(PrimaryButton);
        final before = tester.getRect(button);
        expect(before.bottom, lessThanOrEqualTo(760));

        await tester.dragFrom(const Offset(195, 400), const Offset(0, -600));
        await tester.pumpAndSettle();

        expect(tester.getRect(button), before);
        // The sheet fills the screen under the 100 of the page; 32 and 24 are under the button.
        final sheet = tester.getRect(find.byType(AppBottomSheet));
        expect(sheet.top, 100);
        expect(sheet.bottom - before.bottom, 32 + 24);
        expect(find.text('Friend 13'), findsOneWidget);
        await tester.ensureVisible(find.text('Friend 13'));
        await tester.pump();
        // The last friend is above the footer, not behind it.
        expect(
          tester.getRect(find.text('Friend 13')).bottom,
          lessThanOrEqualTo(tester.getRect(button).top),
        );
        await tester.tap(find.text('Friend 13'));
        await tester.pump();
        expect(find.text('Send invites (1)'), findsOneWidget);
      },
    );
  });

  group('the sheet Invite friends: place and spaces (4.18)', () {
    const meId = '68b53d36-6477-48ac-b1c1-5bd535e9d10d';

    Future<_Room> openSheet(
      WidgetTester tester, {
      Size size = const Size(390, 1400),
    }) async {
      final room = await _open(
        tester,
        size: size,
        setUp: (backend) =>
            backend.events = [sampleEvent(isPublic: false, creator: meId)],
      );
      await tester.tap(find.text('Invite'));
      await tester.pumpAndSettle();
      return room;
    }

    testWidgets(
      'the sheet is 744 high at least, and ends at the bottom of the screen',
      (tester) async {
        await openSheet(tester);

        final sheet = tester.getRect(find.byType(AppBottomSheet));
        expect(sheet.height, 744);
        expect(sheet.bottom, 1400);
        expect(sheet.width, 390);
      },
    );

    testWidgets(
      'on a short screen 100 pixels of the page stay above the sheet',
      (tester) async {
        await openSheet(tester, size: const Size(390, 760));

        expect(tester.getRect(find.byType(AppBottomSheet)).top, 100);
      },
    );

    testWidgets(
      'the sentence has 20 on the left and 12 above it (under the top bar); the rows have 20 on the sides',
      (tester) async {
        await openSheet(tester);

        final sheet = tester.getRect(find.byType(AppBottomSheet));
        final sentence = tester.getRect(
          find.text(
            'Only invited friends can see and vote in this private room.',
          ),
        );
        expect(sentence.left, 20);
        // 12 above the handle, the handle 4, 6, the top bar 64, 6, then the 12 of the content.
        expect(sentence.top, sheet.top + 12 + 4 + 6 + 64 + 6 + 12);
        final row = tester.getRect(find.byType(InviteFriendRow).first);
        expect(row.left, 20);
        expect(row.right, 390 - 20);
      },
    );

    testWidgets('the footer is 28 under the last row and 20 from the left', (
      tester,
    ) async {
      await openSheet(tester);

      final last = tester.getRect(find.byType(InviteFriendRow).last);
      final note = tester.getRect(find.text('Select the friends to invite.'));
      expect(note.left, 20);
      // 20 under the list (its padding), 8 above the footer.
      expect(note.top, last.bottom + 20 + 8);
      final button = tester.getRect(find.byType(PrimaryButton));
      expect(button.left, 20);
      expect(button.right, 390 - 20);
    });

    testWidgets('a message about a problem (a refused vote) has a red dot', (
      tester,
    ) async {
      await _open(
        tester,
        setUp: (backend) => backend.voteAnswer = (options) async => jsonAnswer(
          '{"error": "You are outside the event perimeter (120m away, max allowed 50m)."}',
          403,
        ),
      );

      await tester.tap(find.text('12'));
      await tester.pumpAndSettle();

      final dot = find.descendant(
        of: find.byType(LiveRoomToast),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).shape == BoxShape.circle,
        ),
      );
      expect(
        (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration).color,
        AppColors.textError,
      );
      await tester.pump(LiveRoomPage.toastTime);
    });
  });

  group('the room plays by its clock: everybody hears the same song (4.19, 2026-11-18)', () {
    Map<String, Object?> song(
      String id,
      int score, {
      String? preview,
      String addedAt = '2026-10-18T10:00:00Z',
    }) => sampleQueueRow(
      id: id,
      trackId: 'deezer-$id',
      title: 'Song $id',
      score: score,
      preview: preview ?? 'https://p.test/$id.mp3',
      addedAt: addedAt,
    );

    /// Two songs with a preview: A (12, added second) and B (11, added first).
    List<Map<String, Object?>> two() => [
      song('a', 12, addedAt: '2026-10-18T10:05:00Z'),
      song('b', 11),
    ];

    /// The time of the server in the tests: the clock of the app is fixed ([_now]), and the server says the same
    /// time, so the song of the clock is at the same place whenever the test looks.
    final serverNow = _now.millisecondsSinceEpoch;

    /// The room whose clock says that the song [playing] plays now, since 12 seconds. The votes say that the
    /// song A has the most votes, so a [playing] that is not A is a song that is not the top one.
    Future<_Room> openPlaying(
      WidgetTester tester,
      FakeAudioEngine engine, {
      List<Map<String, Object?>>? queue,
      String playing = 'a',
      Size size = const Size(390, 1400),
      FakeRoomSockets? sockets,
    }) {
      final rows = queue ?? two();
      return _open(
        tester,
        engine: engine,
        size: size,
        sockets: sockets,
        setUp: (backend) {
          backend.queues[_seedId] = rows;
          backend.playbacks[_seedId] = playbackRow(
            track: rows.firstWhere((row) => row['id'] == playing),
            serverTime: serverNow,
            startedAt: serverNow - 12000,
          );
        },
      );
    }

    /// A room whose clock says something else than a song: `UPCOMING`, `ENDED`, or `LIVE` with no song.
    Future<_Room> openWithClock(
      WidgetTester tester,
      FakeAudioEngine engine,
      String status,
    ) {
      return _open(
        tester,
        engine: engine,
        setUp: (backend) {
          backend.queues[_seedId] = two();
          backend.playbacks[_seedId] = playbackRow(
            status: status,
            serverTime: serverNow,
          );
        },
      );
    }

    ProviderContainer containerOf(WidgetTester tester) {
      return ProviderScope.containerOf(
        tester.element(find.byType(MusicRoomApp)),
        listen: false,
      );
    }

    String cardTitle(WidgetTester tester) =>
        tester.widget<LiveRoomNowCard>(find.byType(LiveRoomNowCard)).title;

    testWidgets(
      'opening the room plays the song of the clock from its place, even when it is not the top song',
      (tester) async {
        final engine = FakeAudioEngine();
        // B has fewer votes than A, but the clock of the room says that B plays.
        await openPlaying(tester, engine, playing: 'b');

        expect(engine.loads, ['https://p.test/b.mp3']);
        // The clock says that it started 12 seconds ago: the phone starts there, not at the beginning.
        expect(engine.seeks, [const Duration(seconds: 12)]);
        expect(engine.isPlaying, isTrue);
        expect(cardTitle(tester), 'Song b');
      },
    );

    testWidgets(
      'the song starts at the place of the clock, read after the loading (a slow network does not make it late)',
      (tester) async {
        final engine = FakeAudioEngine();
        await openPlaying(tester, engine);

        // The loading ended, and the place was read at that moment: 12 seconds.
        expect(engine.seeks, [const Duration(seconds: 12)]);
        expect(engine.plays, 1);
      },
    );

    testWidgets(
      'the big card has the badge LIVE where the play button was, and no button',
      (tester) async {
        await openPlaying(tester, FakeAudioEngine());

        final card = find.byType(LiveRoomNowCard);
        expect(
          find.descendant(of: card, matching: find.byType(LiveBadge)),
          findsOneWidget,
        );
        expect(iconNamed('play_14.svg'), findsNothing);
        expect(iconNamed('pause_14.svg'), findsNothing);
      },
    );

    testWidgets('the mini player has the badge LIVE too, and no pause button', (
      tester,
    ) async {
      await openPlaying(tester, FakeAudioEngine());

      expect(
        find.descendant(
          of: find.byType(MiniPlayer),
          matching: find.byType(LiveBadge),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'nobody can stop it: a pause, a move, another song and a stop do nothing while the room plays',
      (tester) async {
        final engine = FakeAudioEngine();
        await openPlaying(tester, engine);
        final player = containerOf(tester)
            .read(playerControllerProvider.notifier);

        await player.pause();
        await player.seek(const Duration(seconds: 3));
        await player.stop();
        await player.toggle(
          const Track(
            id: 'other',
            title: 'Other',
            artist: 'Someone',
            previewUrl: 'https://p.test/other.mp3',
          ),
        );
        await tester.pumpAndSettle();

        expect(engine.pauses, 0);
        expect(engine.stops, 0);
        expect(engine.loads, ['https://p.test/a.mp3']);
        expect(engine.seeks, [const Duration(seconds: 12)]);
        expect(
          containerOf(tester).read(playerControllerProvider).synced,
          isTrue,
        );
      },
    );

    testWidgets(
      'the song of the clock changes by itself when the socket says the next one',
      (tester) async {
        final sockets = FakeRoomSockets();
        final engine = FakeAudioEngine();
        await openPlaying(tester, engine, sockets: sockets);
        sockets.last.open();
        await tester.pumpAndSettle();
        expect(cardTitle(tester), 'Song a');

        // The song ended on the clock of the server, and the next one started: B, now.
        sockets.last.receive(
          jsonEncode(
            playbackRow(
              track: song('b', 11),
              serverTime: serverNow,
              startedAt: serverNow,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(engine.loads, ['https://p.test/a.mp3', 'https://p.test/b.mp3']);
        expect(cardTitle(tester), 'Song b');
        // It started now: the phone starts it from the beginning.
        expect(engine.seeks, [const Duration(seconds: 12)]);
      },
    );

    testWidgets(
      'a vote does not change the song that plays: it only changes the next one',
      (tester) async {
        final engine = FakeAudioEngine();
        await openPlaying(tester, engine, playing: 'b');
        expect(cardTitle(tester), 'Song b');

        // The vote for B (11) takes it to 12, and it goes first, but A is not the song of the clock.
        await tester.tap(find.text('11'));
        await tester.pumpAndSettle();

        expect(cardTitle(tester), 'Song b');
        expect(engine.loads, ['https://p.test/b.mp3']);
      },
    );

    for (final status in ['UPCOMING', 'ENDED', 'LIVE']) {
      testWidgets(
        status == 'LIVE'
            ? 'a room that is live and has no song to play plays nothing'
            : 'a room that is $status plays nothing and has no mini player',
        (tester) async {
          final engine = FakeAudioEngine();
          await openWithClock(tester, engine, status);

          expect(engine.loads, isEmpty);
          expect(find.byType(MiniPlayer), findsNothing);
          expect(find.byType(LiveBadge), findsNothing);
          // The card shows the song with the most votes, with no button to play it.
          expect(cardTitle(tester), 'Song a');
          expect(iconNamed('play_14.svg'), findsNothing);
        },
      );
    }

    testWidgets('leaving the room stops its sound and frees the player', (
      tester,
    ) async {
      final engine = FakeAudioEngine();
      final room = await openPlaying(tester, engine);
      expect(engine.isPlaying, isTrue);

      room.router.go(AppRoutes.home);
      await tester.pumpAndSettle();

      expect(engine.stops, greaterThan(0));
      expect(find.byType(MiniPlayer), findsNothing);
      final player = containerOf(tester).read(playerControllerProvider);
      expect((player.track, player.synced), (null, false));
    });

    testWidgets(
      'a preview that cannot be loaded is not told: the user asked for nothing',
      (tester) async {
        final engine = FakeAudioEngine()..loadError = Exception('expired');
        await openPlaying(tester, engine);

        expect(find.byType(LiveRoomToast), findsNothing);
        expect(find.byType(MiniPlayer), findsNothing);
      },
    );

    group('when the clock of the room cannot be read', () {
      Future<void> openWith(
        WidgetTester tester,
        FakeAudioEngine engine,
        Future<ResponseBody> Function(RequestOptions options) answer,
      ) async {
        await _open(
          tester,
          engine: engine,
          setUp: (backend) {
            backend.queues[_seedId] = two();
            backend.playbackAnswer = answer;
          },
        );
      }

      testWidgets(
        'a backend that does not know the call (404) is told once: an older backend cannot play the room',
        (tester) async {
          final engine = FakeAudioEngine();
          await openWith(
            tester,
            engine,
            (options) async => jsonAnswer('{"detail":"Not found."}', 404),
          );

          expect(find.byType(LiveRoomToast), findsOneWidget);
          expect(find.textContaining('room clock'), findsOneWidget);
          expect(find.textContaining('update the backend'), findsOneWidget);
          expect(engine.loads, isEmpty);

          await tester.pump(LiveRoomPage.toastTime);
          expect(find.byType(LiveRoomToast), findsNothing);
        },
      );

      testWidgets(
        'a backend that fails (500) says that it could not tell what plays, and that the app tries again',
        (tester) async {
          final engine = FakeAudioEngine();
          await openWith(
            tester,
            engine,
            (options) async => jsonAnswer('{"detail":"boom"}', 500),
          );

          expect(find.byType(LiveRoomToast), findsOneWidget);
          expect(
            find.textContaining('could not tell what plays'),
            findsOneWidget,
          );
          expect(find.textContaining('try again'), findsOneWidget);
          expect(engine.loads, isEmpty);
          await tester.pump(LiveRoomPage.toastTime);
        },
      );

      testWidgets(
        'a phone with no network is told nothing about the clock: the red strip of the app says it',
        (tester) async {
          final engine = FakeAudioEngine();
          await openWith(
            tester,
            engine,
            (options) async => throw DioException.connectionError(
              requestOptions: options,
              reason: 'no network',
            ),
          );

          expect(find.byType(LiveRoomToast), findsNothing);
          expect(engine.loads, isEmpty);
        },
      );
    });

    testWidgets(
      'the mini player is at the bottom with the song, 20 from the sides and 8 from the foot',
      (tester) async {
        await openPlaying(tester, FakeAudioEngine());

        final mini = tester.getRect(find.byType(MiniPlayer));
        expect(mini, const Rect.fromLTWH(20, 1400 - 8 - 64, 350, 64));
        expect(
          find.descendant(
            of: find.byType(MiniPlayer),
            matching: find.text('Song a'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('the line and the two times of the card follow the preview', (
      tester,
    ) async {
      final engine = FakeAudioEngine();
      await openPlaying(tester, engine);
      expect(find.text('0:00'), findsOneWidget);

      engine.emitPosition(const Duration(seconds: 15));
      await tester.pumpAndSettle();

      final card = find.byType(LiveRoomNowCard);
      expect(
        find.descendant(of: card, matching: find.text('0:15')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: card, matching: find.text('0:30')),
        findsOneWidget,
      );
      final line = tester.widget<FractionallySizedBox>(
        find.descendant(of: card, matching: find.byType(FractionallySizedBox)),
      );
      expect(line.widthFactor, closeTo(0.5, 0.001));
    });

    testWidgets('a tap on the mini player opens Now Playing', (tester) async {
      final room = await openPlaying(tester, FakeAudioEngine());

      await tester.tap(find.text('Song a').last);
      await tester.pumpAndSettle();

      expect(_where(room.router), AppRoutes.player);
    });

    testWidgets('the end of the page is above the mini player', (tester) async {
      await openPlaying(tester, FakeAudioEngine(), size: const Size(390, 620));

      await tester.dragFrom(const Offset(195, 400), const Offset(0, -3000));
      await tester.pumpAndSettle();

      final last = tester.getRect(find.byType(LiveRoomTrackRow).last);
      final mini = tester.getRect(find.byType(MiniPlayer));
      // 32 under the list, and 76 for the mini player (64 and 4 under it, 8 above).
      expect(last.bottom, 620 - 32 - 76);
      expect(last.bottom, lessThanOrEqualTo(mini.top - 16));
    });

    testWidgets(
      'when not invited to vote in an invite-only room, the vote button is not clickable',
      (tester) async {
        final room = await _open(
          tester,
          setUp: (backend) {
            backend.events = [
              sampleEvent(
                requiresInviteLicense: true,
                isInvited: false,
                creator: 'other-user',
              ),
            ];
            backend.queues[_seedId] = [
              sampleQueueRow(
                id: 'row-1',
                trackId: 'deezer-1',
                title: 'Song 1',
                score: 5,
              ),
            ];
          },
        );

        expect(find.text('Invited guests only'), findsOneWidget);
        // Tap on the vote button for Song 1
        await tester.tap(find.text('5'));
        await tester.pump();
        // Since it is not clickable, no vote request is made!
        expect(room.backend.votes, isEmpty);
      },
    );

    testWidgets(
      'when invited to a private room but not accepted, the vote button is not clickable',
      (tester) async {
        final room = await _open(
          tester,
          setUp: (backend) {
            backend.events = [
              sampleEvent(
                isPublic: false,
                isInvited: true,
                canVote: false,
                creator: 'other-user',
              ),
            ];
            backend.queues[_seedId] = [
              sampleQueueRow(
                id: 'row-1',
                trackId: 'deezer-1',
                title: 'Song 1',
                score: 5,
              ),
            ];
          },
        );

        expect(find.text('Invited guests only'), findsOneWidget);
        await tester.tap(find.text('5'));
        await tester.pump();
        expect(room.backend.votes, isEmpty);
      },
    );
  });
}

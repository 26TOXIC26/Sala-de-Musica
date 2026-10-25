import 'dart:async';
import 'dart:convert';

import 'package:app/app/router/app_routes.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/features/events/create_room_page.dart';
import 'package:app/features/events/events_page.dart';
import 'package:app/features/events/live_room_header.dart';
import 'package:app/features/events/live_room_now_card.dart';
import 'package:app/features/events/live_room_page.dart';
import 'package:app/features/events/live_room_queue.dart';
import 'package:app/features/events/live_room_suggest_button.dart';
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
    overrides: [clockProvider.overrideWithValue(() => _now)],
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
}

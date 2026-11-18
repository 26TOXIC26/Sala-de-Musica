import 'dart:async';
import 'dart:convert';

import 'package:app/core/clock/clock.dart';
import 'package:app/data/player_controller.dart';
import 'package:app/features/playlists/editor_queue_heading.dart';
import 'package:app/features/playlists/editor_sync_banner.dart';
import 'package:app/features/playlists/editor_track_row.dart';
import 'package:app/shared/widgets/reconnecting_pill.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/editor_drag_helpers.dart';
import '../../helpers/fake_audio_engine.dart';
import '../../helpers/fake_auth_backend.dart';
import '../../helpers/fake_room_socket.dart';
import '../../helpers/load_fonts.dart';
import '../../helpers/pump_app.dart';

// The editor with its live link (mini phase 5.13): the bar says what the link does, and what
// the backend sends by the socket shows at once. The socket and the waiting are fakes.

const _id = 'p-live';
final _now = DateTime.utc(2026, 10, 27, 12);

Duration _s(int seconds) => Duration(seconds: seconds);

Map<String, Object?> _row(String id, String title, double position) =>
    samplePlaylistTrack(
      id: id,
      trackId: id,
      title: title,
      artist: 'Artist',
      position: position,
      addedByName: 'Alice Wonder',
      addedAt: '2026-10-27T11:59:30Z',
    );

String _synced(List<Map<String, Object?>> rows, {int version = 1}) =>
    jsonEncode({'type': 'PLAYLIST_SYNCED', 'version': version, 'tracks': rows});

Map<String, Object?> _playlist({
  String? role = 'OWNER',
  bool license = false,
  int songs = 3,
}) => samplePlaylist(
  id: _id,
  title: 'My Crate',
  creatorName: 'Maya',
  myRole: role,
  requiresLicense: license,
  tracks: [
    for (var i = 0; i < songs; i++)
      _row('row-${'abcd'[i]}', 'Song ${'ABCD'[i]}', (i + 1) * 1000),
  ],
);

class _Page {
  _Page(this.backend, this.sockets, this.wait);

  final FakeAuthBackend backend;
  final FakeRoomSockets sockets;
  final FakeWait wait;
}

Future<_Page> _open(
  WidgetTester tester, {
  FakeAuthBackend? backend,
  Map<String, Object?>? playlist,
  bool settle = true,
  FakeAudioEngine? audioEngine,
}) async {
  tester.view.physicalSize = const Size(390, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final fake = backend ?? FakeAuthBackend();
  fake
    ..validAccess = fakeLogin.accessToken
    ..validRefresh = fakeLogin.refreshToken
    ..playlists = [playlist ?? _playlist()];
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  await pumpApp(
    tester,
    location: '/playlists/$_id',
    adapter: fake.adapter,
    settle: settle,
    settleTime: const Duration(milliseconds: 100),
    roomSockets: sockets,
    roomWait: wait,
    audioEngine: audioEngine,
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
  return _Page(fake, sockets, wait);
}

/// Lets the link do what it does after a message or an answer.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

String _cardLine(WidgetTester tester) => tester
    .widget<RichText>(find.textContaining('Curated by', findRichText: true))
    .text
    .toPlainText();

void main() {
  setUpAll(loadAppFonts);

  group('the bar', () {
    testWidgets('says Connecting… until the server accepts the connection', (
      tester,
    ) async {
      final page = await _open(tester);

      expect(page.sockets.sockets, hasLength(1));
      expect(find.text('Connecting…'), findsOneWidget);
      expect(find.text('Real-time sync active'), findsNothing);
      expect(find.text('Live'), findsNothing);
    });

    testWidgets(
      'says Real-time sync active, with Live, when the link is live',
      (tester) async {
        final page = await _open(tester);

        page.sockets.last.open();
        await _settle(tester);

        expect(find.text('Real-time sync active'), findsOneWidget);
        expect(find.text('Live'), findsOneWidget);
        expect(find.text('Connecting…'), findsNothing);
      },
    );

    testWidgets('says Reconnecting… when the connection is lost, and live '
        'again after', (tester) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);

      page.sockets.last.lose();
      await _settle(tester);
      // The bar of the editor says it, and the pill of the app too (6.5).
      expect(
        find.descendant(
          of: find.byType(EditorSyncBanner),
          matching: find.text('Reconnecting…'),
        ),
        findsOneWidget,
      );
      expect(find.byType(ReconnectingPill), findsOneWidget);
      expect(find.text('Live'), findsNothing);

      page.wait.finish(_s(1));
      await _settle(tester);
      expect(page.sockets.sockets, hasLength(2));
      page.sockets.last.open();
      await _settle(tester);

      expect(find.text('Real-time sync active'), findsOneWidget);
      expect(find.text('Reconnecting…'), findsNothing);
      expect(find.byType(ReconnectingPill), findsNothing);
    });

    testWidgets('is 8 under the card, 350 x 40, and the heading is 16 under '
        'it, in every state', (tester) async {
      final page = await _open(tester);

      for (final step in ['connecting', 'live', 'reconnecting']) {
        if (step == 'live') page.sockets.last.open();
        if (step == 'reconnecting') page.sockets.last.lose();
        await _settle(tester);

        expect(
          tester.getRect(find.byType(EditorSyncBanner)),
          const Rect.fromLTWH(20, 216, 350, 40),
          reason: step,
        );
        expect(
          tester.getRect(find.byType(EditorQueueHeading)).top,
          272,
          reason: step,
        );
      }
    });

    testWidgets('is there for a viewer of a licensed playlist too', (
      tester,
    ) async {
      final page = await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', license: true),
      );

      page.sockets.last.open();
      await _settle(tester);

      expect(find.text('Real-time sync active'), findsOneWidget);
    });

    testWidgets('is not there when the playlist cannot be loaded', (
      tester,
    ) async {
      final page = await _open(
        tester,
        playlist: {..._playlist(), 'id': 'other'},
      );

      expect(find.byType(EditorSyncBanner), findsNothing);
      expect(find.text('Try again'), findsOneWidget);
      expect(page.sockets.sockets, isEmpty);
    });
  });

  group('the link', () {
    testWidgets('opens when the playlist is loaded, not before', (
      tester,
    ) async {
      final held = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..playlistDetailAnswer = (options) => held.future;
      final page = await _open(tester, backend: backend, settle: false);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(EditorSyncBanner), findsNothing);
      expect(page.sockets.sockets, isEmpty);

      held.complete(jsonAnswer(jsonEncode(_playlist()), 200));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(page.sockets.sockets, hasLength(1));
      expect(find.text('Connecting…'), findsOneWidget);
    });

    testWidgets('the address is the socket of this playlist, with the token', (
      tester,
    ) async {
      final page = await _open(tester);

      final address = page.sockets.last.address;
      expect(address.path, '/ws/playlists/$_id/');
      expect(address.queryParameters['token'], fakeLogin.accessToken);
      expect(address.scheme, 'ws');
    });

    testWidgets('is closed when the user leaves the editor', (tester) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);

      // The Playlists tab of the bottom bar goes back to the Library.
      await tester.tap(find.text('Playlists').last);
      await tester.pumpAndSettle();

      expect(find.byType(EditorSyncBanner), findsNothing);
      expect(page.sockets.last.closed, isTrue);
    });
  });

  group('what the backend sends', () {
    testWidgets(
      'a move of somebody else: the rows change their order at once',
      (tester) async {
        final page = await _open(tester);
        page.sockets.last.open();
        await _settle(tester);

        page.sockets.last.receive(
          _synced([
            _row('row-c', 'Song C', 500),
            _row('row-a', 'Song A', 1000),
            _row('row-b', 'Song B', 2000),
          ], version: 2),
        );
        await _settle(tester);

        expect(rowTitles(tester), ['Song C', 'Song A', 'Song B']);
      },
    );

    testWidgets(
      'a song that somebody added: a new row, and the card counts it',
      (tester) async {
        final page = await _open(tester);
        page.sockets.last.open();
        await _settle(tester);
        expect(_cardLine(tester), 'Curated by Maya · 3 tracks · 12 min');

        page.sockets.last.receive(
          _synced([
            _row('row-a', 'Song A', 1000),
            _row('row-b', 'Song B', 2000),
            _row('row-c', 'Song C', 3000),
            _row('row-d', 'Song D', 4000),
          ]),
        );
        await _settle(tester);

        expect(rowTitles(tester), ['Song A', 'Song B', 'Song C', 'Song D']);
        expect(_cardLine(tester), 'Curated by Maya · 4 tracks · 16 min');
        expect(find.text('Added by Alice Wonder just now'), findsNWidgets(4));
      },
    );

    testWidgets('a song that somebody removed: the row goes', (tester) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);

      page.sockets.last.receive(
        _synced([_row('row-a', 'Song A', 1000), _row('row-c', 'Song C', 3000)]),
      );
      await _settle(tester);

      expect(rowTitles(tester), ['Song A', 'Song C']);
    });

    testWidgets('the last song removed: the page says there is no song', (
      tester,
    ) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);

      page.sockets.last.receive(_synced(const []));
      await _settle(tester);

      expect(find.byType(EditorTrackRow), findsNothing);
      expect(find.text('No songs yet'), findsOneWidget);
    });

    testWidgets('a viewer of a licensed playlist sees the changes too', (
      tester,
    ) async {
      final page = await _open(
        tester,
        playlist: _playlist(role: 'VIEWER', license: true),
      );
      page.sockets.last.open();
      await _settle(tester);

      page.sockets.last.receive(_synced([_row('row-b', 'Song B', 2000)]));
      await _settle(tester);

      expect(rowTitles(tester), ['Song B']);
    });

    testWidgets('the handles still work on the rows that came by the socket', (
      tester,
    ) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);
      // Somebody added Song D: the backend has it, and the socket tells this phone.
      page.backend.playlists = [_playlist(songs: 4)];
      page.sockets.last.receive(
        _synced([
          _row('row-a', 'Song A', 1000),
          _row('row-b', 'Song B', 2000),
          _row('row-c', 'Song C', 3000),
          _row('row-d', 'Song D', 4000),
        ]),
      );
      await _settle(tester);

      await dragRow(tester, 'Song D', -170);

      expect(rowTitles(tester), ['Song A', 'Song D', 'Song B', 'Song C']);
      expect(page.backend.reorders.single['track_id'], 'row-d');
    });

    testWidgets('while a move is being saved the list is not pulled from under '
        'the finger', (tester) async {
      final gate = Completer<void>();
      final backend = FakeAuthBackend()..holdReorders = gate.future;
      final page = await _open(tester, backend: backend);
      page.sockets.last.open();
      await _settle(tester);
      final gesture = await tester.startGesture(
        tester.getCenter(gripOf('Song A')),
      );
      await tester.pump(const Duration(milliseconds: 300));
      for (var i = 0; i < 6; i++) {
        await gesture.moveBy(const Offset(0, 15));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.up();
      // (The row that was held lands in its place: the call is held, the screen settles.)
      await tester.pumpAndSettle();
      // Song A is one place down (this phone's own move, not saved yet).
      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C']);

      // A list that somebody else made after this phone's move (so it has the version 2).
      page.sockets.last.receive(
        _synced([
          _row('row-c', 'Song C', 500),
          _row('row-a', 'Song A', 1000),
          _row('row-b', 'Song B', 2000),
        ], version: 2),
      );
      await _settle(tester);
      expect(rowTitles(tester), ['Song B', 'Song A', 'Song C']);

      gate.complete();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
      expect(rowTitles(tester), ['Song C', 'Song A', 'Song B']);
    });
  });

  group('while the user holds a song', () {
    Future<TestGesture> hold(WidgetTester tester, String title) async {
      final gesture = await tester.startGesture(
        tester.getCenter(gripOf(title)),
      );
      await tester.pump(const Duration(milliseconds: 300));
      return gesture;
    }

    testWidgets(
      'the list does not change under the finger; it changes when the '
      'song is let go where it was',
      (tester) async {
        final page = await _open(tester);
        page.sockets.last.open();
        await _settle(tester);
        final gesture = await hold(tester, 'Song B');
        // Out (past the slop of the finger, so the drag starts) and back to its own place.
        for (var i = 0; i < 4; i++) {
          await gesture.moveBy(const Offset(0, 10));
          await tester.pump(const Duration(milliseconds: 30));
        }
        for (var i = 0; i < 4; i++) {
          await gesture.moveBy(const Offset(0, -10));
          await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.pump(const Duration(milliseconds: 50));

        page.sockets.last.receive(
          _synced([
            _row('row-c', 'Song C', 500),
            _row('row-a', 'Song A', 1000),
            _row('row-b', 'Song B', 2000),
          ], version: 2),
        );
        await _settle(tester);
        expect(rowTitles(tester).where((t) => t != 'Song B'), [
          'Song A',
          'Song C',
        ]);

        await gesture.up();
        await tester.pumpAndSettle();

        expect(rowTitles(tester), ['Song C', 'Song A', 'Song B']);
        expect(page.backend.reorders, isEmpty);
      },
    );

    testWidgets(
      'a drop that moves the song is saved, and then the message shows',
      (tester) async {
        final page = await _open(tester);
        page.sockets.last.open();
        await _settle(tester);
        final gesture = await hold(tester, 'Song A');
        for (var i = 0; i < 6; i++) {
          await gesture.moveBy(const Offset(0, 15));
          await tester.pump(const Duration(milliseconds: 30));
        }
        page.sockets.last.receive(
          _synced([
            _row('row-b', 'Song B', 2000),
            _row('row-c', 'Song C', 3000),
            _row('row-a', 'Song A', 3500),
            _row('row-z', 'Song Z by somebody', 4000),
          ], version: 2),
        );
        await _settle(tester);

        await gesture.up();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pumpAndSettle();

        expect(page.backend.reorders.single['track_id'], 'row-a');
        expect(rowTitles(tester), [
          'Song B',
          'Song C',
          'Song A',
          'Song Z by somebody',
        ]);
      },
    );
  });

  group('after the connection was lost', () {
    testWidgets('the playlist is read again before the next try: what was '
        'missed shows', (tester) async {
      final page = await _open(tester);
      page.sockets.last.open();
      await _settle(tester);
      page.sockets.last.lose();
      await _settle(tester);
      page.backend.playlists = [
        samplePlaylist(
          id: _id,
          title: 'My Crate',
          creatorName: 'Maya',
          tracks: [_row('row-z', 'Song Z', 1000)],
        ),
      ];

      page.wait.finish(_s(1));
      await _settle(tester);

      expect(rowTitles(tester), ['Song Z']);
      expect(page.backend.playlistDetailCalls, 2);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('the music of the playlist follows the others (it can be played while it is modified)', () {
    Map<String, Object?> song(String id, String title, double position) =>
        samplePlaylistTrack(
          id: id,
          trackId: id,
          title: title,
          artist: 'Artist',
          position: position,
          addedByName: 'Alice Wonder',
          addedAt: '2026-10-27T11:59:30Z',
          preview: 'https://example.com/$id.mp3',
        );

    final a = song('row-a', 'Song A', 1000);
    final b = song('row-b', 'Song B', 2000);
    final c = song('row-c', 'Song C', 3000);

    Map<String, Object?> playlist() => samplePlaylist(
      id: _id,
      title: 'My Crate',
      creatorName: 'Maya',
      myRole: 'OWNER',
      tracks: [a, b, c],
    );

    ProviderContainer container(WidgetTester tester) =>
        ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));

    PlayerState player(WidgetTester tester) =>
        container(tester).read(playerControllerProvider);

    /// The editor is open and live, and the user plays [title] (a tap on its row).
    Future<_Page> playing(WidgetTester tester, String title) async {
      final engine = FakeAudioEngine();
      final page = await _open(
        tester,
        playlist: playlist(),
        audioEngine: engine,
      );
      page.sockets.last.open();
      await _settle(tester);
      await tester.tap(find.text(title));
      await _settle(tester);
      engine.ready();
      await _settle(tester);
      expect(player(tester).track?.title, title);
      expect(player(tester).status, PlayStatus.playing);
      expect(player(tester).queuePlaylistId, _id);
      return page;
    }

    testWidgets(
      'somebody moves a song: the song that comes next is the one after the song that plays, now',
      (tester) async {
        final page = await playing(tester, 'Song A');
        expect(player(tester).nextTrack?.title, 'Song B');

        page.sockets.last.receive(
          _synced([a, song('row-c', 'Song C', 1500), b], version: 2),
        );
        await _settle(tester);

        expect(rowTitles(tester), ['Song A', 'Song C', 'Song B']);
        expect(player(tester).nextTrack?.title, 'Song C');
        // What plays is not cut.
        expect(player(tester).track?.title, 'Song A');
        expect(player(tester).status, PlayStatus.playing);
      },
    );

    testWidgets(
      'somebody removes the song that plays: it plays to its end, and the song that took its place comes next',
      (tester) async {
        final page = await playing(tester, 'Song B');

        page.sockets.last.receive(_synced([a, c], version: 2));
        await _settle(tester);

        expect(rowTitles(tester), ['Song A', 'Song C']);
        expect(player(tester).track?.title, 'Song B');
        expect(player(tester).status, PlayStatus.playing);
        expect(player(tester).nextTrack?.title, 'Song C');
      },
    );

    testWidgets(
      'the live link stays open while the music of the playlist plays, even when the editor is closed',
      (tester) async {
        final page = await playing(tester, 'Song A');

        // The Playlists tab of the bottom bar goes back to the Library.
        await tester.tap(find.text('Playlists').last);
        await tester.pumpAndSettle();
        expect(find.byType(EditorSyncBanner), findsNothing);
        expect(page.sockets.last.closed, isFalse);

        page.sockets.last.receive(
          _synced([song('row-b', 'Song B', 500), a, c], version: 2),
        );
        await _settle(tester);

        expect(player(tester).track?.title, 'Song A');
        expect(player(tester).previousTrack?.title, 'Song B');
        expect(player(tester).nextTrack?.title, 'Song C');

        // The music stops: nothing needs the playlist any more, and its link closes.
        await container(tester).read(playerControllerProvider.notifier).stop();
        await _settle(tester);
        expect(page.sockets.last.closed, isTrue);
      },
    );
  });
}

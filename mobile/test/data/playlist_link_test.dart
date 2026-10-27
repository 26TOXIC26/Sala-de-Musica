import 'dart:async';
import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/clock/clock.dart';
import 'package:app/core/config/server_address_provider.dart';
import 'package:app/core/realtime/socket_link.dart';
import 'package:app/data/auth_controller.dart';
import 'package:app/data/auth_session.dart';
import 'package:app/data/playlist_detail_controller.dart';
import 'package:app/data/playlist_link.dart';
import 'package:app/data/token_store.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_room_socket.dart';
import '../helpers/memory_token_store.dart';
import '../helpers/pump_app.dart';

// The live link of a playlist (mini phase 5.13): it opens the socket of the playlist when the
// playlist is loaded, shows every `PLAYLIST_SYNCED` in the list, pings the server, and when
// the connection is lost it waits (1, 2, 4, 8, 16, 30 seconds), reads the playlist again and
// connects again. The socket and the waiting are fakes that the test controls. (The loop
// itself is the one of the live room, `SocketLink`, which its own tests cover in detail.)

const _alice = AuthSession(accessToken: 'access-1', refreshToken: 'refresh-1');
const _seed = 'bc1cc07a-3f31-418b-8019-ea0094138a6c';
const _rowA = '44367cf3-231f-426b-b85d-ef740149aec4';
const _rowB = '31d85db2-0639-4edc-863b-329f623c1a43';
const _rowC = '3eddcd93-8c37-495a-8bce-9064163d27d6';

const _ping = '{"action":"ping"}';

Duration _s(int seconds) => Duration(seconds: seconds);

/// What the server sends when the songs change: all of them, in order.
String _synced(List<Map<String, Object?>> rows, {int version = 1}) =>
    jsonEncode({'type': 'PLAYLIST_SYNCED', 'version': version, 'tracks': rows});

Map<String, Object?> _row(String id, String title, double position) =>
    samplePlaylistTrack(id: id, title: title, position: position);

class _Time {
  DateTime now = DateTime(2026, 10, 27, 20);
}

class _Link {
  _Link(this.container, this.backend, this.sockets, this.wait, this.time);

  final ProviderContainer container;
  final FakeAuthBackend backend;
  final FakeRoomSockets sockets;
  final FakeWait wait;
  final _Time time;

  /// Every change of the status, in order.
  final List<RoomLinkStatus> statuses = [];

  late ProviderSubscription<RoomLinkStatus> subscription;

  RoomLinkStatus get status => container.read(playlistLinkProvider(_seed));
  AsyncValue<PlaylistDetail> get detail =>
      container.read(playlistDetailProvider(_seed));
  List<String> get ids =>
      detail.value!.playlist.tracks.map((t) => t.id).toList();
  List<String> get titles =>
      detail.value!.playlist.tracks.map((t) => t.title).toList();

  /// Starts the link, like a page that watches it.
  void watch() {
    subscription = container.listen(
      playlistLinkProvider(_seed),
      (_, next) => statuses.add(next),
    );
  }

  /// Waits (in real time, a little) until [ok] is true.
  Future<void> until(bool Function() ok, [String? what]) async {
    final giveUp = DateTime.now().add(const Duration(seconds: 3));
    while (!ok() && DateTime.now().isBefore(giveUp)) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    await pumpEventQueue();
    expect(ok(), isTrue, reason: what);
  }

  Future<FakeRoomSocket> connecting() async {
    watch();
    await until(() => sockets.sockets.isNotEmpty, 'the first connection');
    return sockets.last;
  }

  Future<FakeRoomSocket> live() async {
    final socket = await connecting();
    socket.open();
    await until(() => status == RoomLinkStatus.live, 'live');
    return socket;
  }

  PlaylistDetailController get controller =>
      container.read(playlistDetailProvider(_seed).notifier);
}

Future<_Link> _start({FakeAuthBackend? backend}) async {
  final fake = backend ?? FakeAuthBackend();
  final sockets = FakeRoomSockets();
  final wait = FakeWait();
  final time = _Time();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(
        await fakePreferences({serverAddressKey: 'http://192.168.1.20:8000'}),
      ),
      clientInfoProvider.overrideWithValue(fakeClientInfo),
      httpClientAdapterProvider.overrideWithValue(fake.adapter),
      tokenStoreProvider.overrideWithValue(MemoryTokenStore(_alice)),
      clockProvider.overrideWithValue(() => time.now),
      sockets.override,
      wait.override,
    ],
  );
  addTearDown(container.dispose);
  await container.read(authControllerProvider.future);
  return _Link(container, fake, sockets, wait, time);
}

void main() {
  group('the first connection', () {
    test('nothing is opened until the playlist is loaded', () async {
      final held = Completer<ResponseBody>();
      final backend = FakeAuthBackend()
        ..playlistDetailAnswer = (options) => held.future;
      final link = await _start(backend: backend);

      link.watch();
      await pumpEventQueue();

      expect(link.detail.isLoading, isTrue);
      expect(link.sockets.sockets, isEmpty);
      expect(link.status, RoomLinkStatus.connecting);
      held.complete(jsonAnswer(jsonEncode(link.backend.playlists.first), 200));
      await link.until(() => link.sockets.sockets.length == 1);
    });

    test('it opens the socket of the playlist, with the token and the server '
        'address', () async {
      final link = await _start();

      final socket = await link.connecting();

      expect(
        socket.address.toString(),
        'ws://192.168.1.20:8000/ws/playlists/$_seed/?token=access-1',
      );
      expect(link.sockets.sockets, hasLength(1));
    });

    test(
      'the status is connecting until the server accepts, then live',
      () async {
        final link = await _start();

        final socket = await link.connecting();
        expect(link.status, RoomLinkStatus.connecting);
        socket.open();
        await link.until(() => link.status == RoomLinkStatus.live);

        expect(link.statuses, [RoomLinkStatus.live]);
      },
    );

    test('a playlist that cannot be loaded has no link', () async {
      final backend = FakeAuthBackend()
        ..playlists = []
        ..playlistMembers = {};
      final link = await _start(backend: backend);

      link.watch();
      await link.until(() => link.detail.hasError);
      await pumpEventQueue();

      expect(link.sockets.sockets, isEmpty);
      expect(link.status, RoomLinkStatus.connecting);
    });

    test('a playlist that is loaded already: the link opens at once', () async {
      final link = await _start();
      // (Somebody listens to the playlist, so it is not dropped when it is loaded.)
      link.container.listen(playlistDetailProvider(_seed), (_, _) {});
      await link.container.read(playlistDetailProvider(_seed).future);
      expect(link.detail.hasValue, isTrue);

      link.watch();
      await link.until(() => link.sockets.sockets.isNotEmpty);

      expect(link.sockets.sockets, hasLength(1));
    });

    test('the first connection does not read the playlist again', () async {
      final link = await _start();

      await link.live();

      expect(link.backend.playlistDetailCalls, 1);
    });
  });

  group('a message of the server', () {
    test('PLAYLIST_SYNCED puts the songs in the list, in the order of the '
        'message', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(
        _synced([
          _row(_rowC, 'Strobe', 1000),
          _row(_rowA, 'Resonance', 2000),
          _row('new-row', 'Added by somebody', 3000),
        ], version: 2),
      );
      await link.until(() => link.ids.length == 3 && link.ids.first == _rowC);

      expect(link.ids, [_rowC, _rowA, 'new-row']);
      expect(link.titles.last, 'Added by somebody');
      expect(link.detail.value!.playlist.version, 2);
      expect(link.detail.value!.playlist.tracksCount, 3);
      expect(link.detail.value!.playlist.title, 'Late Night Coding Radio');
    });

    test(
      'every message is the whole list: a song that is not in it is gone',
      () async {
        final link = await _start();
        final socket = await link.live();

        socket.receive(_synced([_row(_rowB, 'Midnight City', 1000)]));
        await link.until(() => link.ids.length == 1);

        expect(link.ids, [_rowB]);
      },
    );

    test('an empty list empties the playlist', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(_synced(const []));
      await link.until(() => link.ids.isEmpty);

      expect(link.detail.value!.playlist.tracksCount, 0);
    });

    test('a message that is not PLAYLIST_SYNCED is ignored', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive('{"action": "pong"}');
      socket.receive('{"type": "QUEUE_UPDATED", "queue": []}');
      socket.receive('{"type": "OTHER"}');
      await pumpEventQueue();

      expect(link.ids, [_rowA, _rowB, _rowC]);
    });

    test(
      'a message that is broken is ignored, and the next one still works',
      () async {
        final link = await _start();
        final socket = await link.live();

        socket.receive('not json at all');
        socket.receive('[1, 2, 3]');
        socket.receive('null');
        socket.receive('{"type": "PLAYLIST_SYNCED"}');
        socket.receive(
          '{"type": "PLAYLIST_SYNCED", "version": "2", "tracks": []}',
        );
        socket.receive(
          '{"type": "PLAYLIST_SYNCED", "version": 2, "tracks": "x"}',
        );
        await pumpEventQueue();
        expect(link.ids, [_rowA, _rowB, _rowC]);

        socket.receive(
          _synced([_row(_rowB, 'Midnight City', 1000)], version: 2),
        );
        await link.until(() => link.ids.length == 1);

        expect(link.ids, [_rowB]);
      },
    );

    test('a row that is not a song is left out', () async {
      final link = await _start();
      final socket = await link.live();

      socket.receive(
        jsonEncode({
          'type': 'PLAYLIST_SYNCED',
          'version': 1,
          'tracks': [
            _row(_rowB, 'Midnight City', 1000),
            {'title': 'no id'},
            'x',
          ],
        }),
      );
      await link.until(() => link.ids.length == 1);

      expect(link.ids, [_rowB]);
    });

    test(
      'a list of an older version than the one on the screen is ignored',
      () async {
        final backend = FakeAuthBackend()
          ..playlists = [samplePlaylist(version: 5)];
        final link = await _start(backend: backend);
        final socket = await link.live();

        socket.receive(
          _synced([_row(_rowB, 'Midnight City', 1000)], version: 4),
        );
        await pumpEventQueue();
        expect(link.ids, [_rowA, _rowB, _rowC]);
        expect(link.detail.value!.playlist.version, 5);

        socket.receive(
          _synced([_row(_rowB, 'Midnight City', 1000)], version: 5),
        );
        await link.until(() => link.ids.length == 1);
        expect(link.detail.value!.playlist.version, 5);
      },
    );
  });

  group('the connection is lost', () {
    test(
      'the status is reconnecting, then the playlist is read again, then it is '
      'live again',
      () async {
        final link = await _start();
        final first = await link.live();
        expect(link.backend.playlistDetailCalls, 1);

        first.lose();
        await link.until(() => link.status == RoomLinkStatus.reconnecting);
        link.backend.playlists = [
          samplePlaylist(tracks: [_row(_rowC, 'Strobe', 500)]),
        ];
        link.wait.finish(_s(1));
        await link.until(() => link.sockets.sockets.length == 2);

        expect(link.backend.playlistDetailCalls, 2);
        expect(link.ids, [_rowC]);
        link.sockets.last.open();
        await link.until(() => link.status == RoomLinkStatus.live);
        expect(link.statuses, [
          RoomLinkStatus.live,
          RoomLinkStatus.reconnecting,
          RoomLinkStatus.live,
        ]);
      },
    );

    test('a connection that is refused waits 1, 2, 4 seconds', () async {
      final link = await _start();
      final first = await link.live();

      first.lose();
      await link.until(() => link.wait.waiting(_s(1)) == 1);
      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);
      link.sockets.last.refuse();
      await link.until(() => link.wait.waiting(_s(2)) == 1);
      link.wait.finish(_s(2));
      await link.until(() => link.sockets.sockets.length == 3);
      link.sockets.last.refuse();

      await link.until(() => link.wait.waiting(_s(4)) == 1);
      expect(link.status, RoomLinkStatus.reconnecting);
    });

    test('the playlist that is read again keeps the notices', () async {
      final link = await _start();
      final first = await link.live();
      link.controller
        ..move(0, 2)
        ..acknowledgeConflict();
      await pumpEventQueue();

      first.lose();
      await link.until(() => link.status == RoomLinkStatus.reconnecting);
      link.wait.finish(_s(1));
      await link.until(() => link.sockets.sockets.length == 2);

      expect(link.detail.hasValue, isTrue);
    });
  });

  group('the pings', () {
    test('every 20 seconds the app pings', () async {
      final link = await _start();
      final socket = await link.live();

      await link.until(() => link.wait.waiting(_s(20)) == 1);
      link.wait.finish(_s(20));
      await link.until(() => socket.sent.length == 1);

      expect(socket.sent, [_ping]);
    });

    test(
      'a connection that is silent for 50 seconds is closed and opened again',
      () async {
        final link = await _start();
        final socket = await link.live();

        await link.until(() => link.wait.waiting(_s(20)) == 1);
        link.time.now = link.time.now.add(_s(60));
        link.wait.finish(_s(20));
        await link.until(() => socket.closed);

        expect(socket.closed, isTrue);
      },
    );

    test('a message of the server keeps the connection alive', () async {
      final link = await _start();
      final socket = await link.live();

      await link.until(() => link.wait.waiting(_s(20)) == 1);
      link.time.now = link.time.now.add(_s(40));
      socket.receive('{"action": "pong"}');
      await pumpEventQueue();
      link.time.now = link.time.now.add(_s(40));
      link.wait.finish(_s(20));
      await pumpEventQueue();

      expect(socket.closed, isFalse);
    });
  });

  group('the end of the link', () {
    test('the connection is closed when the page is closed', () async {
      final link = await _start();
      final socket = await link.live();

      link.subscription.close();
      await link.until(() => socket.closed);

      expect(socket.closed, isTrue);
    });

    test('the connection is closed when the user logs out', () async {
      final link = await _start();
      final socket = await link.live();

      await link.container.read(authControllerProvider.notifier).signOut();
      await link.until(() => socket.closed);

      expect(socket.closed, isTrue);
    });

    test('the link stops when the playlist cannot be loaded any more, and '
        'starts again after Try again', () async {
      final link = await _start();
      final first = await link.live();
      link.backend.playlistDetailAnswer = (options) async =>
          jsonAnswer('{"detail": "No Playlist matches the given query."}', 404);

      await link.controller.reload();
      await link.until(() => first.closed);
      expect(link.detail.hasError, isTrue);
      expect(link.status, RoomLinkStatus.connecting);

      link.backend.playlistDetailAnswer = null;
      await link.controller.reload();
      await link.until(() => link.sockets.sockets.length == 2);
      link.sockets.last.open();
      await link.until(() => link.status == RoomLinkStatus.live);
    });

    test('a reload that works keeps the same connection', () async {
      final link = await _start();
      await link.live();

      await link.controller.reload();
      await pumpEventQueue();

      expect(link.sockets.sockets, hasLength(1));
      expect(link.status, RoomLinkStatus.live);
    });
  });
}

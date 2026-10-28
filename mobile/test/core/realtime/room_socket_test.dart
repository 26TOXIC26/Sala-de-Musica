import 'dart:async';
import 'dart:io';

import 'package:app/core/realtime/room_socket.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

// The address of the socket of a room, and the real connection (mini phase 4.16). The real
// connection is tried on a small server that lives inside the test (the loopback address
// of this computer): nothing goes out on the internet.

const _id = '1e684429-2d40-4da5-8f23-37ad4b691cf7';

void main() {
  group('deviceSocketAddress (mini phase 7.5)', () {
    test('the socket of a device, with player=1 for the device itself', () {
      expect(
        deviceSocketAddress(
          serverAddress: 'http://192.168.1.20:8000',
          deviceId: 'd-1',
          token: 'abc',
        ).toString(),
        'ws://192.168.1.20:8000/ws/devices/d-1/?token=abc',
      );
      expect(
        deviceSocketAddress(
          serverAddress: 'https://music.example.com',
          deviceId: 'd-1',
          token: 'abc',
          player: true,
        ).toString(),
        'wss://music.example.com/ws/devices/d-1/?token=abc&player=1',
      );
    });
  });

  group('playlistSocketAddress (mini phase 5.13)', () {
    test('the path is /ws/playlists/<id>/ with the slash at the end', () {
      final address = playlistSocketAddress(
        serverAddress: 'http://localhost:8000',
        playlistId: _id,
        token: 'abc',
      );

      expect(address.path, '/ws/playlists/$_id/');
      expect(
        address.toString(),
        'ws://localhost:8000/ws/playlists/$_id/?token=abc',
      );
    });

    test('http becomes ws, https becomes wss, and the port is kept', () {
      final plain = playlistSocketAddress(
        serverAddress: 'http://192.168.1.20:8000',
        playlistId: _id,
        token: 'abc',
      );
      final secure = playlistSocketAddress(
        serverAddress: 'https://music.example.com',
        playlistId: _id,
        token: 'abc',
      );

      expect(plain.scheme, 'ws');
      expect(plain.port, 8000);
      expect(secure.scheme, 'wss');
      expect(
        secure.toString(),
        'wss://music.example.com/ws/playlists/$_id/?token=abc',
      );
    });

    test('the token is written safely in the address', () {
      final address = playlistSocketAddress(
        serverAddress: 'http://localhost:8000',
        playlistId: _id,
        token: 'a b&c=d',
      );

      expect(address.queryParameters, {'token': 'a b&c=d'});
    });

    test(
      'a room and a playlist with the same id do not have the same address',
      () {
        expect(
          playlistSocketAddress(
            serverAddress: 'http://h',
            playlistId: _id,
            token: 't',
          ),
          isNot(
            roomSocketAddress(
              serverAddress: 'http://h',
              eventId: _id,
              token: 't',
            ),
          ),
        );
      },
    );
  });

  group('roomSocketAddress', () {
    test('http becomes ws, and the port is kept', () {
      final address = roomSocketAddress(
        serverAddress: 'http://192.168.1.20:8000',
        eventId: _id,
        token: 'abc',
      );

      expect(address.scheme, 'ws');
      expect(address.host, '192.168.1.20');
      expect(address.port, 8000);
    });

    test('https becomes wss', () {
      final address = roomSocketAddress(
        serverAddress: 'https://music.example.com',
        eventId: _id,
        token: 'abc',
      );

      expect(address.scheme, 'wss');
      expect(address.host, 'music.example.com');
    });

    test('a server address with no port has no port', () {
      expect(
        roomSocketAddress(
          serverAddress: 'http://music.example.com',
          eventId: _id,
          token: 'abc',
        ).toString(),
        'ws://music.example.com/ws/events/$_id/?token=abc',
      );
    });

    test('the path is /ws/events/<id>/ with the slash at the end', () {
      final address = roomSocketAddress(
        serverAddress: 'http://localhost:8000',
        eventId: _id,
        token: 'abc',
      );

      expect(address.path, '/ws/events/$_id/');
      expect(
        address.toString(),
        'ws://localhost:8000/ws/events/$_id/?token=abc',
      );
    });

    test('the token is the query, and it is written safely', () {
      final address = roomSocketAddress(
        serverAddress: 'http://localhost:8000',
        eventId: _id,
        token: 'a+b/c d&e=f',
      );

      expect(address.queryParameters, {'token': 'a+b/c d&e=f'});
      expect(address.query, isNot(contains(' ')));
      expect(address.query, isNot(contains('&e')));
    });

    test('spaces and a slash at the end of the server address are cleaned', () {
      expect(
        roomSocketAddress(
          serverAddress: '  http://localhost:8000/  ',
          eventId: _id,
          token: 'abc',
        ).toString(),
        'ws://localhost:8000/ws/events/$_id/?token=abc',
      );
    });
  });

  group('ChannelRoomSocket on a real connection', () {
    late HttpServer server;
    final received = <String>[];
    late Completer<WebSocket> served;

    setUp(() async {
      received.clear();
      served = Completer<WebSocket>();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((request) async {
        final socket = await WebSocketTransformer.upgrade(request);
        socket.listen((message) {
          received.add(message as String);
          socket.add('echo: $message');
        });
        served.complete(socket);
      });
    });

    Uri address() => Uri.parse('ws://127.0.0.1:${server.port}/ws/events/x/');

    test('it opens, sends a text, and reads the answer', () async {
      final socket = ChannelRoomSocket(WebSocketChannel.connect(address()));
      addTearDown(socket.close);

      await socket.ready;
      socket.send('hello');

      expect(await socket.messages.first, 'echo: hello');
      expect(received, ['hello']);
    });

    test('a binary message is not a text and is left out', () async {
      final socket = ChannelRoomSocket(WebSocketChannel.connect(address()));
      addTearDown(socket.close);
      await socket.ready;
      final server = await served.future;

      final texts = <String>[];
      final listening = socket.messages.listen(texts.add);
      addTearDown(listening.cancel);
      server.add([1, 2, 3]);
      server.add('text');
      await Future<void>.delayed(const Duration(milliseconds: 200));

      expect(texts, ['text']);
    });

    test('the stream ends when the server closes the connection', () async {
      final socket = ChannelRoomSocket(WebSocketChannel.connect(address()));
      await socket.ready;
      final server = await served.future;

      final ended = socket.messages.toList();
      await server.close();

      expect(await ended, isEmpty);
    });

    test('close() ends the stream, and closing twice is fine', () async {
      final socket = ChannelRoomSocket(WebSocketChannel.connect(address()));
      await socket.ready;

      final ended = socket.messages.toList();
      await socket.close();
      await socket.close();

      expect(await ended, isEmpty);
    });

    test('a server that is not there makes ready fail', () async {
      final port = server.port;
      await server.close(force: true);
      final socket = ChannelRoomSocket(
        WebSocketChannel.connect(Uri.parse('ws://127.0.0.1:$port/ws/')),
      );

      await expectLater(socket.ready, throwsA(isA<Object>()));
    });
  });
}

import 'package:app/data/room_playback.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// What plays in a room, as the clock of the room says it (the answer of `GET events/{id}/playback/` and the
// message `PLAYBACK` of the socket), and the clock of the server as a phone knows it.

const _start = 1795132800000; // 2026-11-20 00:00:00 UTC

Map<String, Object?> _answer({
  String status = 'LIVE',
  Object? track = 'seed',
  int serverTime = _start + 12000,
  int? startedAt = _start,
}) {
  final row = playbackRow(
    status: status,
    track: track == null ? null : sampleQueueRow(id: 'row-1', title: 'Song'),
    serverTime: serverTime,
    startedAt: startedAt,
  );
  return row;
}

void main() {
  group('RoomPlayback.fromAnswer', () {
    test('reads the song that plays, since when, and how far it is', () {
      final playback = RoomPlayback.fromAnswer(_answer())!;

      expect(playback.status, RoomStatus.live);
      expect(playback.track!.title, 'Song');
      expect(playback.serverTimeMs, _start + 12000);
      expect(playback.startedAtMs, _start);
      expect(playback.positionMs, 12000);
      expect(playback.lengthMs, 30000);
      expect(playback.endsAtMs, _start + 30000);
      expect(playback.nextChangeAtMs, _start + 30000);
      expect(playback.cycle, 0);
      expect(playback.isPlaying, isTrue);
    });

    test('a room that did not start, or that is over, plays nothing', () {
      for (final (word, status) in [
        ('UPCOMING', RoomStatus.upcoming),
        ('ENDED', RoomStatus.ended),
      ]) {
        final playback = RoomPlayback.fromAnswer(
          _answer(status: word, track: null),
        )!;

        expect(playback.status, status);
        expect(playback.track, isNull);
        expect(playback.startedAtMs, isNull);
        expect(playback.isPlaying, isFalse);
      }
    });

    test('a live room with no song yet plays nothing', () {
      final playback = RoomPlayback.fromAnswer(_answer(track: null))!;

      expect(playback.status, RoomStatus.live);
      expect(playback.isPlaying, isFalse);
    });

    test('an answer that is not one is null', () {
      expect(RoomPlayback.fromAnswer(null), isNull);
      expect(RoomPlayback.fromAnswer('LIVE'), isNull);
      expect(RoomPlayback.fromAnswer(<Object?>[]), isNull);
      expect(RoomPlayback.fromAnswer({'status': 'LIVE'}), isNull);
      expect(RoomPlayback.fromAnswer({'server_time': 5}), isNull);
      expect(
        RoomPlayback.fromAnswer({'status': 'SOMETHING', 'server_time': 5}),
        isNull,
      );
    });

    test('a value of the wrong type is ignored, and a number can come as a decimal', () {
      final playback = RoomPlayback.fromAnswer({
        ..._answer(),
        'started_at': 'yesterday',
        'length_ms': null,
        'cycle': '3',
        'server_time': (_start + 12000).toDouble(),
      })!;

      expect(playback.startedAtMs, isNull);
      expect(playback.isPlaying, isFalse);
      expect(playback.lengthMs, 30000);
      expect(playback.cycle, 0);
      expect(playback.serverTimeMs, _start + 12000);
    });
  });

  group('where the song is', () {
    final playback = RoomPlayback.fromAnswer(_answer())!;

    test('positionAt is the time since the start, kept inside the song', () {
      expect(playback.positionAt(_start), Duration.zero);
      expect(
        playback.positionAt(_start + 12345),
        const Duration(milliseconds: 12345),
      );
      expect(playback.positionAt(_start + 99000), const Duration(seconds: 30));
      expect(playback.positionAt(_start - 5000), Duration.zero);
    });

    test(
      'it ends at the end of the song, or of the room when it comes first',
      () {
        expect(playback.endedAt(_start + 29999), isFalse);
        expect(playback.endedAt(_start + 30000), isTrue);
        final cut = RoomPlayback(
          status: RoomStatus.live,
          serverTimeMs: _start,
          endsAtMs: _start + 15000,
        );
        expect(cut.endedAt(_start + 15000), isTrue);
        expect(
          RoomPlayback(status: RoomStatus.live, serverTimeMs: 1).endedAt(10),
          isFalse,
        );
      },
    );

    test('a answer with no start has the position zero', () {
      expect(
        const RoomPlayback(
          status: RoomStatus.upcoming,
          serverTimeMs: 1,
        ).positionAt(10000),
        Duration.zero,
      );
    });

    test('two answers with the same things are equal, and one change makes them different', () {
      expect(
        RoomPlayback.fromAnswer(_answer()),
        RoomPlayback.fromAnswer(_answer()),
      );
      expect(
        RoomPlayback.fromAnswer(_answer()).hashCode,
        RoomPlayback.fromAnswer(_answer()).hashCode,
      );
      expect(
        RoomPlayback.fromAnswer(_answer()),
        isNot(RoomPlayback.fromAnswer(_answer(serverTime: _start + 13000))),
      );
      expect(
        RoomPlayback.fromAnswer(_answer()),
        isNot(RoomPlayback.fromAnswer(_answer(startedAt: _start + 1))),
      );
    });

    test('toString names the song', () {
      expect(playback.toString(), 'RoomPlayback(RoomStatus.live, Song, 12000)');
    });
  });

  group('ServerClock', () {
    late DateTime phone;
    late ServerClock clock;

    setUp(() {
      phone = DateTime.fromMillisecondsSinceEpoch(_start + 100000, isUtc: true);
      clock = ServerClock(() => phone);
    });

    test('knows nothing at first: the server is where the phone is', () {
      expect(clock.known, isFalse);
      expect(clock.differenceMs, 0);
      expect(clock.nowMs(), phone.millisecondsSinceEpoch);
    });

    test(
      'a message of the server gives the difference between the two clocks',
      () {
        // The server is 2 seconds ahead of the phone.
        clock.observe(_start + 102000);

        expect(clock.known, isTrue);
        expect(clock.differenceMs, 2000);
        expect(clock.nowMs(), _start + 102000);
        phone = phone.add(const Duration(seconds: 10));
        expect(clock.nowMs(), _start + 112000);
      },
    );

    test('a phone that is ahead of the server has a negative difference', () {
      clock.observe(_start + 97000);

      expect(clock.differenceMs, -3000);
    });

    test('it keeps the biggest difference of the last messages: the quickest message is the truest', () {
      // The truth is +2000. The messages that came slowly say less (they lost the time of the road).
      clock.observe(_start + 101700); // +1700 (300 ms on the road)
      clock.observe(_start + 102000); // +2000 (no time on the road)
      clock.observe(_start + 101200); // +1200 (800 ms on the road)

      expect(clock.differenceMs, 2000);
    });

    test('it forgets the old messages: only the last 8 count', () {
      clock.observe(_start + 150000); // +50000, a wrong one
      for (var i = 0; i < ServerClock.kept; i++) {
        clock.observe(_start + 102000);
      }

      expect(clock.differenceMs, 2000);
    });

    test('the moment of arrival can be given', () {
      clock.observe(
        _start + 5000,
        receivedAt: DateTime.fromMillisecondsSinceEpoch(_start + 3000),
      );

      expect(clock.differenceMs, 2000);
    });
  });
}

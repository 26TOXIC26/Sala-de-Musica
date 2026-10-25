import 'package:app/data/event_room.dart';
import 'package:app/data/queue_track.dart';
import 'package:app/features/events/live_room_data.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

// The data of the live room (mini phases 4.13 and 4.14): what the page shows for an event
// and its ranked queue.

final _now = DateTime(2026, 10, 25, 20, 30);

EventRoom _event({
  String title = 'Sunday Rooftop Session',
  String host = 'Maya Lin',
  bool isPublic = true,
  DateTime? start,
  DateTime? end,
}) {
  return EventRoom(
    id: 'e1',
    title: title,
    creatorId: 'u1',
    creatorName: host,
    isPublic: isPublic,
    windowStart: start,
    windowEnd: end,
  );
}

QueueTrack _track(
  String id, {
  String title = 'Song',
  String artist = 'Artist',
  String? art,
  int score = 5,
  int myVote = 0,
}) {
  return QueueTrack(
    id: id,
    trackId: 'd$id',
    title: title,
    artist: artist,
    artworkUrl: art,
    score: score,
    myVote: myVote,
  );
}

void main() {
  group('LiveRoomData.fromRoom', () {
    test('has the title, the host and public or private of the event', () {
      final room = LiveRoomData.fromRoom(_event(), const [], now: _now);

      expect(room.title, 'Sunday Rooftop Session');
      expect(room.hostName, 'Maya Lin');
      expect(room.isPublic, isTrue);
      expect(
        LiveRoomData.fromRoom(
          _event(isPublic: false),
          const [],
          now: _now,
        ).isPublic,
        isFalse,
      );
    });

    test('an event with no window is live: LIVE ROOM and Voting active', () {
      final room = LiveRoomData.fromRoom(_event(), const [], now: _now);

      expect(room.statusLabel, 'LIVE ROOM');
      expect(room.votingLabel, 'Voting active');
    });

    test('inside the window it is live', () {
      final room = LiveRoomData.fromRoom(
        _event(
          start: DateTime(2026, 10, 25, 20),
          end: DateTime(2026, 10, 26, 1),
        ),
        const [],
        now: _now,
      );

      expect(room.statusLabel, 'LIVE ROOM');
      expect(room.votingLabel, 'Voting active');
    });

    test('before the window it is UPCOMING and says when it starts', () {
      final room = LiveRoomData.fromRoom(
        _event(
          start: DateTime(2026, 10, 25, 21),
          end: DateTime(2026, 10, 26, 2),
        ),
        const [],
        now: _now,
      );

      expect(room.statusLabel, 'UPCOMING');
      expect(room.votingLabel, 'Starts in 30m');
    });

    test('after the window it is ENDED and the voting is closed', () {
      final room = LiveRoomData.fromRoom(
        _event(
          start: DateTime(2026, 10, 24, 20),
          end: DateTime(2026, 10, 25, 1),
        ),
        const [],
        now: _now,
      );

      expect(room.statusLabel, 'ENDED');
      expect(room.votingLabel, 'Voting closed');
    });

    test(
      'the queue keeps the order of the backend, with the score as the votes',
      () {
        final room = LiveRoomData.fromRoom(_event(), [
          _track('a', title: 'First', score: 15),
          _track('b', title: 'Second', score: 12),
          _track('c', title: 'Third', score: 7),
        ], now: _now);

        expect(room.queue.map((t) => t.title), ['First', 'Second', 'Third']);
        expect(room.queue.map((t) => t.votes), [15, 12, 7]);
        expect(room.queue.map((t) => t.id), ['a', 'b', 'c']);
      },
    );

    test('the song at the top is the first of the queue', () {
      final room = LiveRoomData.fromRoom(_event(), [
        _track('a', title: 'First'),
        _track('b', title: 'Second'),
      ], now: _now);

      expect(room.top?.title, 'First');
      expect(room.top?.id, 'a');
    });

    test('an empty queue has no song at the top', () {
      final room = LiveRoomData.fromRoom(_event(), const [], now: _now);

      expect(room.top, isNull);
      expect(room.queue, isEmpty);
    });

    test('only an up vote is mine: 1 yes, 0 and -1 no', () {
      final room = LiveRoomData.fromRoom(_event(), [
        _track('a', myVote: 1),
        _track('b', myVote: 0),
        _track('c', myVote: -1),
      ], now: _now);

      expect(room.queue.map((t) => t.isMine), [true, false, false]);
    });

    test(
      'a cover address becomes a network picture, no address no picture',
      () {
        final room = LiveRoomData.fromRoom(_event(), [
          _track('a', art: 'https://x.test/a.jpg'),
          _track('b'),
        ], now: _now);

        expect(room.queue[0].cover, isA<NetworkImage>());
        expect(
          (room.queue[0].cover! as NetworkImage).url,
          'https://x.test/a.jpg',
        );
        expect(room.queue[1].cover, isNull);
      },
    );
  });

  group('the defaults', () {
    test(
      'a room has the words LIVE ROOM, no voting line, no top song, an empty '
      'queue',
      () {
        const room = LiveRoomData(title: 'x', hostName: 'y', isPublic: false);

        expect(room.statusLabel, 'LIVE ROOM');
        expect(room.votingLabel, isNull);
        expect(room.top, isNull);
        expect(room.queue, isEmpty);
      },
    );

    test('a song that is not marked is not mine, has no cover and no id', () {
      const track = LiveRoomTrack(title: 'a', artist: 'b', votes: 2);

      expect(track.isMine, isFalse);
      expect(track.cover, isNull);
      expect(track.id, '');
    });
  });
}

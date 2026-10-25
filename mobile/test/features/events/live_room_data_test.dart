import 'package:app/features/events/live_room_data.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

// The data of the live room (mini phase 4.13). Until 4.14 the page shows the sample of
// the Figma frame `1:1355`.

void main() {
  group('the sample of the Figma frame', () {
    const room = LiveRoomData.sample;

    test('is the room Sunday Rooftop Session, hosted by Maya Lin, public', () {
      expect(room.title, 'Sunday Rooftop Session');
      expect(room.hostName, 'Maya Lin');
      expect(room.isPublic, isTrue);
      expect(room.statusLabel, 'LIVE ROOM');
      expect(room.votingLabel, 'Voting active');
    });

    test('has the song Daylight at the top', () {
      expect(room.top?.title, 'Daylight');
      expect(room.top?.artist, 'Harry Styles (BADBADNOTGOOD Rework)');
      expect(room.top?.cover, isNotNull);
    });

    test('has three songs, the best first: Borderline 24, Telepatía 19, Redbone 14', () {
      expect(room.queue.map((t) => t.title), [
        'Borderline',
        'Telepatía',
        'Redbone',
      ]);
      expect(room.queue.map((t) => t.votes), [24, 19, 14]);
      expect(room.queue.map((t) => t.artist), [
        'Tame Impala',
        'Kali Uchis',
        'Childish Gambino',
      ]);
    });

    test('only the first song is one that I voted for', () {
      expect(room.queue.map((t) => t.isMine), [true, false, false]);
    });

    test('every song has a cover', () {
      for (final track in room.queue) {
        expect(track.cover, isNotNull, reason: track.title);
      }
    });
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

    test('a song that is not marked is not mine, and has no cover', () {
      const track = LiveRoomTrack(title: 'a', artist: 'b', votes: 2);

      expect(track.isMine, isFalse);
      expect(track.cover, isNull);
    });
  });

  group('the pictures of the sample', () {
    test('the names of the files are the ones of the assets', () {
      expect(
        [
          for (final track in [
            LiveRoomData.sample.top!,
            ...LiveRoomData.sample.queue,
          ])
            (track.cover! as AssetImage).assetName,
        ],
        [
          'assets/images/room_daylight.jpg',
          'assets/images/room_borderline.jpg',
          'assets/images/room_telepatia.jpg',
          'assets/images/room_redbone.jpg',
        ],
      );
    });

    testWidgets('the four files are in the app', (tester) async {
      for (final name in [
        'room_daylight',
        'room_borderline',
        'room_telepatia',
        'room_redbone',
      ]) {
        final data = await tester.runAsync(
          () => rootBundle.load('assets/images/$name.jpg'),
        );
        expect(data!.lengthInBytes, greaterThan(1000), reason: name);
      }
    });

    test('the song at the top has 24 votes, like the first of the queue', () {
      expect(LiveRoomData.sample.top?.votes, 24);
    });
  });
}

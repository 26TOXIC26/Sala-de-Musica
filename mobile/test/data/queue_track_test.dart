import 'package:app/data/queue_track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';

// One song of the queue of an event (mini phase 4.14): the answer of `GET
// events/{id}/queue/` of the real backend (read on 2026-10-25).

void main() {
  group('fromAnswer', () {
    test('reads a row of the real backend', () {
      final track = QueueTrack.fromAnswer(
        sampleQueueRow(
          art: 'https://e-cdns-images.dzcdn.net/a.jpg',
          preview: 'https://p.test/a.mp3',
          myVote: 1,
        ),
      )!;

      expect(track.id, 'ce69a2ce-b929-47f5-9fcd-471153bee40a');
      expect(track.trackId, '3135556');
      expect(track.title, 'Harder, Better, Faster, Stronger');
      expect(track.artist, 'Daft Punk');
      expect(track.artworkUrl, 'https://e-cdns-images.dzcdn.net/a.jpg');
      expect(track.previewUrl, 'https://p.test/a.mp3');
      expect(track.durationSec, 224);
      expect(track.score, 15);
      expect(track.addedBy, '68b53d36-6477-48ac-b1c1-5bd535e9d10d');
      expect(track.myVote, 1);
    });

    test('a row with no id is not a song', () {
      expect(QueueTrack.fromAnswer({'title': 'x'}), isNull);
      expect(QueueTrack.fromAnswer({'id': '  ', 'title': 'x'}), isNull);
      expect(QueueTrack.fromAnswer('x'), isNull);
      expect(QueueTrack.fromAnswer(null), isNull);
      expect(QueueTrack.fromAnswer(<Object?>[]), isNull);
    });

    test(
      'a title or an artist that is missing: Untitled and Unknown artist',
      () {
        final track = QueueTrack.fromAnswer({'id': 'a'})!;

        expect(track.title, 'Untitled');
        expect(track.artist, 'Unknown artist');
        expect(
          QueueTrack.fromAnswer({'id': 'a', 'title': '   ', 'artist': ' '})!
              .title,
          'Untitled',
        );
      },
    );

    test('the texts are trimmed', () {
      final track = QueueTrack.fromAnswer({
        'id': ' a ',
        'title': '  Song ',
        'artist': ' Me ',
      })!;

      expect(track.id, 'a');
      expect(track.title, 'Song');
      expect(track.artist, 'Me');
    });

    test('an empty or missing cover and preview are null', () {
      final empty = QueueTrack.fromAnswer(
        sampleQueueRow(art: '', preview: ''),
      )!;
      final none = QueueTrack.fromAnswer(sampleQueueRow())!;

      expect(empty.artworkUrl, isNull);
      expect(empty.previewUrl, isNull);
      expect(none.artworkUrl, isNull);
      expect(none.previewUrl, isNull);
    });

    test('the score can be negative; a score that is not a number is 0', () {
      expect(QueueTrack.fromAnswer(sampleQueueRow(score: -3))!.score, -3);
      expect(QueueTrack.fromAnswer({'id': 'a', 'score': 'x'})!.score, 0);
      expect(QueueTrack.fromAnswer({'id': 'a', 'score': 4.0})!.score, 4);
      expect(QueueTrack.fromAnswer({'id': 'a'})!.score, 0);
    });

    test('a length that is not a positive number is 0', () {
      expect(
        QueueTrack.fromAnswer(sampleQueueRow(duration: 0))!.durationSec,
        0,
      );
      expect(
        QueueTrack.fromAnswer(sampleQueueRow(duration: -5))!.durationSec,
        0,
      );
      expect(
        QueueTrack.fromAnswer({'id': 'a', 'duration_sec': 'x'})!.durationSec,
        0,
      );
      expect(
        QueueTrack.fromAnswer({'id': 'a', 'duration_sec': 12.9})!.durationSec,
        12,
      );
    });

    test('my vote is 1, -1 or 0: anything else is 0', () {
      expect(QueueTrack.fromAnswer(sampleQueueRow(myVote: 1))!.myVote, 1);
      expect(QueueTrack.fromAnswer(sampleQueueRow(myVote: -1))!.myVote, -1);
      expect(QueueTrack.fromAnswer(sampleQueueRow(myVote: 0))!.myVote, 0);
      expect(QueueTrack.fromAnswer({'id': 'a', 'my_vote': 5})!.myVote, 0);
      expect(QueueTrack.fromAnswer({'id': 'a', 'my_vote': '1'})!.myVote, 0);
      expect(QueueTrack.fromAnswer({'id': 'a', 'my_vote': 1.0})!.myVote, 1);
      expect(QueueTrack.fromAnswer({'id': 'a'})!.myVote, 0);
    });

    test(
      'the id of the song at Deezer and the user who added it can be missing',
      () {
        final track = QueueTrack.fromAnswer({'id': 'a'})!;

        expect(track.trackId, '');
        expect(track.addedBy, '');
      },
    );
  });

  group('isMine and withVote', () {
    test('only an up vote is mine', () {
      expect(QueueTrack.fromAnswer(sampleQueueRow(myVote: 1))!.isMine, isTrue);
      expect(
        QueueTrack.fromAnswer(sampleQueueRow(myVote: -1))!.isMine,
        isFalse,
      );
      expect(QueueTrack.fromAnswer(sampleQueueRow(myVote: 0))!.isMine, isFalse);
    });

    test('withVote changes the score and my vote and keeps the rest', () {
      final track = QueueTrack.fromAnswer(
        sampleQueueRow(
          art: 'https://a.test/a.jpg',
          preview: 'https://a.test/a.mp3',
        ),
      )!;

      final voted = track.withVote(score: 16, myVote: 1);

      expect(voted.score, 16);
      expect(voted.myVote, 1);
      expect(voted.isMine, isTrue);
      expect(voted.id, track.id);
      expect(voted.trackId, track.trackId);
      expect(voted.title, track.title);
      expect(voted.artist, track.artist);
      expect(voted.artworkUrl, track.artworkUrl);
      expect(voted.previewUrl, track.previewUrl);
      expect(voted.durationSec, track.durationSec);
      expect(voted.addedBy, track.addedBy);
    });
  });

  group('more checks from the break run (4.14)', () {
    test('a song made by hand has a score of 0, no vote and no length', () {
      const track = QueueTrack(id: 'a', trackId: 'd', title: 't', artist: 'x');

      expect(track.score, 0);
      expect(track.myVote, 0);
      expect(track.durationSec, 0);
      expect(track.isMine, isFalse);
      expect(track.addedBy, '');
      expect(track.artworkUrl, isNull);
      expect(track.previewUrl, isNull);
    });

    test('a very short song keeps its length: 3 seconds are 3', () {
      expect(
        QueueTrack.fromAnswer(sampleQueueRow(duration: 3))!.durationSec,
        3,
      );
      expect(
        QueueTrack.fromAnswer(sampleQueueRow(duration: 1))!.durationSec,
        1,
      );
    });
  });

  group('the time that a song was added (4.15)', () {
    test('is read from added_at', () {
      final track = QueueTrack.fromAnswer(
        sampleQueueRow(addedAt: '2026-10-18T17:33:58.529696Z'),
      )!;

      expect(track.addedAt, DateTime.utc(2026, 10, 18, 17, 33, 58, 529, 696));
    });

    test('is null when it is missing or not a date', () {
      expect(QueueTrack.fromAnswer({'id': 'a'})!.addedAt, isNull);
      expect(
        QueueTrack.fromAnswer({'id': 'a', 'added_at': 'x'})!.addedAt,
        isNull,
      );
      expect(
        QueueTrack.fromAnswer({'id': 'a', 'added_at': 5})!.addedAt,
        isNull,
      );
    });

    test('stays when the vote changes', () {
      final track = QueueTrack.fromAnswer(sampleQueueRow())!;

      expect(track.withVote(score: 1, myVote: 1).addedAt, track.addedAt);
    });
  });

  group('toTrack (4.19)', () {
    test('gives the song for the player: the Deezer id, the texts, the cover, the length and the preview', () {
      final row = QueueTrack.fromAnswer(
        sampleQueueRow(
          id: 'row-1',
          trackId: '3135556',
          title: 'Harder, Better, Faster, Stronger',
          artist: 'Daft Punk',
          art: 'https://e-cdns-images.dzcdn.net/a.jpg',
          duration: 224,
          preview: 'https://p.test/a.mp3',
          score: 15,
          myVote: 1,
        ),
      )!;

      final track = row.toTrack();

      expect(track.id, '3135556');
      expect(track.title, 'Harder, Better, Faster, Stronger');
      expect(track.artist, 'Daft Punk');
      expect(track.artworkUrl, 'https://e-cdns-images.dzcdn.net/a.jpg');
      expect(track.durationSec, 224);
      expect(track.previewUrl, 'https://p.test/a.mp3');
      expect(track.album, '');
    });

    test('a song with no cover and no preview keeps them null', () {
      final track = QueueTrack.fromAnswer(sampleQueueRow())!.toTrack();

      expect(track.artworkUrl, isNull);
      expect(track.previewUrl, isNull);
    });
  });
}

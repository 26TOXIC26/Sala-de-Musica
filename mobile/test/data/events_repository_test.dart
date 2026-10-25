import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/core/location/distance.dart';
import 'package:app/data/events_repository.dart';
import 'package:app/data/new_event.dart';
import 'package:app/data/track.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

// The calls about events (mini phase 4.6).

EventsRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return EventsRepository(dio);
}

void main() {
  test('fetchEvents asks GET events/ and gives the events', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(jsonEncode([sampleEvent()]), 200),
    );

    final events = await _repositoryWith(adapter).fetchEvents();

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'http://localhost:8000/api/events/');
    expect(events, hasLength(1));
    expect(events.single.title, '42 School Rooftop Party');
  });

  test('fetchInvitations asks GET events/invitations/', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(
        jsonEncode([sampleEvent(id: 'i1', title: 'Midnight Grooves')]),
        200,
      ),
    );

    final events = await _repositoryWith(adapter).fetchInvitations();

    expect(
      adapter.requests.single.uri.toString(),
      'http://localhost:8000/api/events/invitations/',
    );
    expect(events.single.title, 'Midnight Grooves');
  });

  test('an empty list is no event', () async {
    final repository = _repositoryWith(FakeHttpAdapter.answers(200, '[]'));

    expect(await repository.fetchEvents(), isEmpty);
    expect(await repository.fetchInvitations(), isEmpty);
  });

  test('a row with no id is left out; the others stay, in order', () async {
    final rows = [
      sampleEvent(id: 'a', title: 'A'),
      {'title': 'No id'},
      'junk',
      sampleEvent(id: 'b', title: 'B'),
    ];
    final repository = _repositoryWith(
      FakeHttpAdapter((options) async => jsonAnswer(jsonEncode(rows), 200)),
    );

    final events = await repository.fetchEvents();

    expect(events.map((event) => event.title), ['A', 'B']);
  });

  test('a login that is dead (401) says so', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(401, '{"detail": "Given token not valid"}'),
    );

    for (final call in [repository.fetchEvents, repository.fetchInvitations]) {
      await expectLater(
        call(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
    }
  });

  test('a crash of the backend (500) is a server problem', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(500, '<html>Server Error</html>', 'text/html'),
    );

    await expectLater(
      repository.fetchEvents(),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
  });

  test('no server: the exception says so', () async {
    await expectLater(
      _repositoryWith(FakeHttpAdapter.down()).fetchInvitations(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      ),
    );
  });

  test('an answer that is not a list is an unknown problem', () async {
    for (final body in ['{}', '{"results": []}', '"hello"', '5']) {
      await expectLater(
        _repositoryWith(FakeHttpAdapter.answers(200, body)).fetchEvents(),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unknown,
          ),
        ),
        reason: body,
      );
    }
  });

  group('createEvent (4.12)', () {
    NewEvent event({double? radius, double? latitude, double? longitude}) {
      return NewEvent(
        title: 'Midnight Grooves',
        isPublic: true,
        latitude: latitude,
        longitude: longitude,
        radiusMeters: radius,
        start: DateTime.utc(2026, 10, 25, 21),
        end: DateTime.utc(2026, 10, 26, 2),
      );
    }

    test('asks POST events/ with the body of the event', () async {
      final adapter = FakeHttpAdapter(
        (options) async =>
            jsonAnswer(jsonEncode(sampleEvent(title: 'Midnight Grooves')), 201),
      );

      await _repositoryWith(adapter).createEvent(event(radius: 80));

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(request.uri.toString(), 'http://localhost:8000/api/events/');
      expect(request.data, event(radius: 80).toJson());
    });

    test('gives the new event, with its id', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          jsonEncode(sampleEvent(id: 'abc-1', title: 'Midnight Grooves')),
          201,
        ),
      );

      final created = await _repositoryWith(adapter).createEvent(event());

      expect(created.id, 'abc-1');
      expect(created.title, 'Midnight Grooves');
    });

    test(
      'a bad value (400) is thrown with the sentence of the backend',
      () async {
        final repository = _repositoryWith(
          FakeHttpAdapter.answers(
            400,
            '{"title": ["Ensure this field has no more than 200 characters."]}',
          ),
        );

        await expectLater(
          repository.createEvent(event()),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
                .having(
                  (e) => e.message,
                  'message',
                  'Ensure this field has no more than 200 characters.',
                ),
          ),
        );
      },
    );

    test('a server that is off is thrown as no network', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.createEvent(event()),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not an event is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(201, '{"ok": true}'),
      );

      await expectLater(
        repository.createEvent(event()),
        throwsA(isA<ApiException>()),
      );
    });

    test('a 403 is thrown as not allowed', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(403, '{"detail": "No."}'),
      );

      await expectLater(
        repository.createEvent(event()),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.forbidden,
          ),
        ),
      );
    });
  });

  group('fetchEvent and fetchQueue (4.14)', () {
    test('fetchEvent asks GET events/{id}/ and gives the event', () async {
      final adapter = FakeHttpAdapter(
        (options) async =>
            jsonAnswer(jsonEncode(sampleEvent(title: 'Room')), 200),
      );

      final event = await _repositoryWith(adapter).fetchEvent('abc');

      final request = adapter.requests.single;
      expect(request.method, 'GET');
      expect(request.uri.toString(), 'http://localhost:8000/api/events/abc/');
      expect(event.title, 'Room');
    });

    test('a room that does not exist (404) is thrown as not found', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(
          404,
          '{"detail": "No EventRoom matches the given query."}',
        ),
      );

      await expectLater(
        repository.fetchEvent('abc'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('an answer that is not an event is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(200, '{"ok": 1}'),
      );

      await expectLater(
        repository.fetchEvent('abc'),
        throwsA(isA<ApiException>()),
      );
    });

    test('fetchQueue asks GET events/{id}/queue/ and keeps the order of the answer', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(seedQueue()), 200),
      );

      final queue = await _repositoryWith(adapter).fetchQueue('abc');

      expect(
        adapter.requests.single.uri.toString(),
        'http://localhost:8000/api/events/abc/queue/',
      );
      expect(queue.map((t) => t.title), [
        'Harder, Better, Faster, Stronger',
        'One More Time',
        'Around the World',
      ]);
      expect(queue.map((t) => t.score), [15, 12, 7]);
    });

    test('an empty queue is no song', () async {
      final repository = _repositoryWith(FakeHttpAdapter.answers(200, '[]'));

      expect(await repository.fetchQueue('abc'), isEmpty);
    });

    test('a row that is not a song is left out', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(200, '[{"title": "no id"}, 5, null]'),
      );

      expect(await repository.fetchQueue('abc'), isEmpty);
    });

    test('a queue that is not a list is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(200, '{"a": 1}'),
      );

      await expectLater(
        repository.fetchQueue('abc'),
        throwsA(isA<ApiException>()),
      );
    });

    test('a server that is off is thrown as no network', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      for (final call in [
        repository.fetchEvent('a'),
        repository.fetchQueue('a'),
      ]) {
        await expectLater(
          call,
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.noNetwork,
            ),
          ),
        );
      }
    });
  });

  group('vote (4.15)', () {
    test('asks POST events/{id}/tracks/{row}/vote/ with the value 1', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          '{"track_id": "r1", "new_score": 13, "my_vote": 1}',
          200,
        ),
      );

      final result = await _repositoryWith(adapter).vote('e1', 'r1');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/events/e1/tracks/r1/vote/',
      );
      expect(request.data, {'value': 1});
      expect(result.newScore, 13);
      expect(result.myVote, 1);
    });

    test(
      'sends the position when it is given, and the value that is asked',
      () async {
        final adapter = FakeHttpAdapter(
          (options) async => jsonAnswer(
            '{"track_id": "r1", "new_score": 1, "my_vote": -1}',
            200,
          ),
        );

        await _repositoryWith(adapter).vote(
          'e1',
          'r1',
          value: -1,
          position: const GeoPoint(48.8966, 2.3184),
        );

        expect(adapter.requests.single.data, {
          'value': -1,
          'latitude': 48.8966,
          'longitude': 2.3184,
        });
      },
    );

    test(
      'a refusal (403) is thrown with the sentence of the backend',
      () async {
        final repository = _repositoryWith(
          FakeHttpAdapter.answers(
            403,
            '{"error": "You are outside the event perimeter (120m away, max allowed 50m)."}',
          ),
        );

        await expectLater(
          repository.vote('e1', 'r1'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
                .having(
                  (e) => e.message,
                  'message',
                  'You are outside the event perimeter (120m away, max allowed 50m).',
                ),
          ),
        );
      },
    );

    test('a server that is off is thrown as no network', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.vote('e1', 'r1'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a vote is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(200, '{"ok": 1}'),
      );

      await expectLater(
        repository.vote('e1', 'r1'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('suggestTrack (4.17)', () {
    const song = Track(
      id: '3135556',
      title: 'Harder, Better, Faster, Stronger',
      artist: 'Daft Punk',
      album: 'Discovery',
      artworkUrl: 'https://cdn-images.example.com/cover.jpg',
      durationSec: 224,
      previewUrl: 'https://cdnt-preview.example.com/preview.mp3',
    );

    test(
      'asks POST events/{id}/tracks/ with the song, and gives the new row',
      () async {
        final adapter = FakeHttpAdapter(
          (options) async => jsonAnswer(
            jsonEncode(
              sampleQueueRow(id: 'row-9', trackId: '3135556', score: 0),
            ),
            201,
          ),
        );

        final row = await _repositoryWith(adapter).suggestTrack('e1', song);

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/events/e1/tracks/',
        );
        expect(request.data, {
          'track_id': '3135556',
          'title': 'Harder, Better, Faster, Stronger',
          'artist': 'Daft Punk',
          'album_art_url': 'https://cdn-images.example.com/cover.jpg',
          'preview_audio_url': 'https://cdnt-preview.example.com/preview.mp3',
          'duration_sec': 224,
        });
        expect(row.id, 'row-9');
        expect(row.trackId, '3135556');
        expect(row.score, 0);
        expect(row.myVote, 0);
      },
    );

    test('a song with no cover and no preview sends neither (the backend refuses null)', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(sampleQueueRow()), 201),
      );

      await _repositoryWith(adapter).suggestTrack(
        'e1',
        const Track(id: '7', title: 'Plain', artist: 'Nobody'),
      );

      expect(adapter.requests.single.data, {
        'track_id': '7',
        'title': 'Plain',
        'artist': 'Nobody',
        'duration_sec': 0,
      });
    });

    test('a song that is in the queue already (400) is thrown with the sentence of the backend', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(
          400,
          '{"error": "Track is already in the queue. You can upvote it!"}',
        ),
      );

      await expectLater(
        repository.suggestTrack('e1', song),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.message,
                'message',
                'Track is already in the queue. You can upvote it!',
              ),
        ),
      );
    });

    test('a private room that the user cannot see (403) is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(
          403,
          '{"error": "This event is private. You need an invitation."}',
        ),
      );

      await expectLater(
        repository.suggestTrack('e1', song),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'This event is private. You need an invitation.',
              ),
        ),
      );
    });

    test('a server that is off is thrown as no network', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.suggestTrack('e1', song),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a row of the queue is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(201, '{"ok": 1}'),
      );

      await expectLater(
        repository.suggestTrack('e1', song),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('invite (4.18)', () {
    test('asks POST events/{id}/invite/ with the user_id', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          '{"message": "Bob Dylan has been invited to the event."}',
          200,
        ),
      );

      await _repositoryWith(adapter).invite('e1', 'u-bob');

      final request = adapter.requests.single;
      expect(request.method, 'POST');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/events/e1/invite/',
      );
      expect(request.data, {'user_id': 'u-bob'});
    });

    test('a refusal (403, not the host) is thrown with the sentence of the backend', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(
          403,
          '{"error": "Only the event host can send invites."}',
        ),
      );

      await expectLater(
        repository.invite('e1', 'u-bob'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the event host can send invites.',
              ),
        ),
      );
    });

    test('an event or a person that is not there (404) is thrown', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(404, '{"detail": "Not found."}'),
      );

      await expectLater(
        repository.invite('e1', 'u-nobody'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('a server that is off is thrown as no network', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.invite('e1', 'u-bob'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });
  });
}

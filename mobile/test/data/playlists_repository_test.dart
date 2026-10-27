import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/new_playlist.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlist_changes.dart';
import 'package:app/data/playlists_repository.dart';
import 'package:app/data/track.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fake_auth_backend.dart';
import '../helpers/fake_http_adapter.dart';
import '../helpers/pump_app.dart';

// The calls about playlists (mini phase 5.6).

PlaylistsRepository _repositoryWith(FakeHttpAdapter adapter) {
  final dio = createDio(
    serverAddress: 'http://localhost:8000',
    clientInfo: fakeClientInfo,
    adapter: adapter,
  );
  return PlaylistsRepository(dio);
}

void main() {
  test('fetchPlaylists asks GET playlists/ and gives the playlists', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(jsonEncode([samplePlaylist()]), 200),
    );

    final playlists = await _repositoryWith(adapter).fetchPlaylists();

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.toString(), 'http://localhost:8000/api/playlists/');
    expect(playlists, hasLength(1));
    expect(playlists.single.title, 'Late Night Coding Radio');
    expect(playlists.single.tracks, hasLength(3));
    expect(playlists.single.myRole, PlaylistRole.owner);
  });

  test('the playlists keep the order of the answer', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(
        jsonEncode([
          samplePlaylist(id: 'b', title: 'Second'),
          samplePlaylist(id: 'a', title: 'First'),
        ]),
        200,
      ),
    );

    final playlists = await _repositoryWith(adapter).fetchPlaylists();

    expect(playlists.map((playlist) => playlist.id), ['b', 'a']);
  });

  test('an empty list is no playlist', () async {
    final playlists = await _repositoryWith(FakeHttpAdapter.answers(200, '[]'))
        .fetchPlaylists();

    expect(playlists, isEmpty);
  });

  test('a row with no id is left out', () async {
    final adapter = FakeHttpAdapter(
      (options) async => jsonAnswer(
        jsonEncode([
          {'title': 'No id'},
          samplePlaylist(),
          'text',
        ]),
        200,
      ),
    );

    final playlists = await _repositoryWith(adapter).fetchPlaylists();

    expect(playlists, hasLength(1));
  });

  test('an answer that is not a list is a problem', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(200, '{"results": []}'),
    );

    expect(repository.fetchPlaylists(), throwsA(isA<ApiException>()));
  });

  test('a login that is dead (401) is an ApiException, unauthorized', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(401, '{"detail": "Token is invalid"}'),
    );

    await expectLater(
      repository.fetchPlaylists(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.unauthorized,
        ),
      ),
    );
  });

  test('a server that is off is an ApiException, noNetwork', () async {
    final repository = _repositoryWith(FakeHttpAdapter.down());

    await expectLater(
      repository.fetchPlaylists(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.kind,
          'kind',
          ApiErrorKind.noNetwork,
        ),
      ),
    );
  });

  test('a crash of the backend (500) is an ApiException', () async {
    final repository = _repositoryWith(
      FakeHttpAdapter.answers(500, '<html>Server Error</html>', 'text/html'),
    );

    await expectLater(
      repository.fetchPlaylists(),
      throwsA(isA<ApiException>()),
    );
  });

  group('createPlaylist', () {
    test(
      'asks POST playlists/ with the body, and gives the new playlist',
      () async {
        final adapter = FakeHttpAdapter(
          (options) async => jsonAnswer(
            jsonEncode(
              samplePlaylist(
                id: 'new-1',
                title: 'Late Night Synthesis',
                description: 'Set the mood',
                tracks: [],
                members: 1,
              ),
            ),
            201,
          ),
        );

        final created = await _repositoryWith(adapter).createPlaylist(
          const NewPlaylist(
            title: ' Late Night Synthesis ',
            description: 'Set the mood',
            isPublic: false,
            requiresLicense: true,
          ),
        );

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(request.uri.toString(), 'http://localhost:8000/api/playlists/');
        expect(request.data, {
          'title': 'Late Night Synthesis',
          'description': 'Set the mood',
          'is_public': false,
          'requires_license': true,
        });
        expect(created.id, 'new-1');
        expect(created.title, 'Late Night Synthesis');
        expect(created.myRole, PlaylistRole.owner);
        expect(created.tracks, isEmpty);
      },
    );

    test('a refusal of the title (400) is an ApiException with the sentence of '
        'the backend under the field', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(
          400,
          '{"title": ["This field may not be blank."]}',
        ),
      );

      await expectLater(
        repository.createPlaylist(const NewPlaylist(title: 'x')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.fieldErrors['title'],
                'title',
                'This field may not be blank.',
              ),
        ),
      );
    });

    test('a login that is dead (401) is unauthorized', () async {
      final repository = _repositoryWith(
        FakeHttpAdapter.answers(401, '{"detail": "Token is invalid"}'),
      );

      await expectLater(
        repository.createPlaylist(const NewPlaylist(title: 'x')),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.unauthorized,
          ),
        ),
      );
    });

    test('a server that is off is noNetwork', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.createPlaylist(const NewPlaylist(title: 'x')),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.noNetwork,
          ),
        ),
      );
    });

    test('an answer that is not a playlist is a problem', () async {
      final repository = _repositoryWith(FakeHttpAdapter.answers(201, '{}'));

      await expectLater(
        repository.createPlaylist(const NewPlaylist(title: 'x')),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('fetchPlaylist', () {
    test(
      'asks GET playlists/{id}/ and gives the playlist with its songs',
      () async {
        final adapter = FakeHttpAdapter(
          (options) async => jsonAnswer(jsonEncode(samplePlaylist()), 200),
        );

        final playlist = await _repositoryWith(adapter)
            .fetchPlaylist('bc1cc07a-3f31-418b-8019-ea0094138a6c');

        final request = adapter.requests.single;
        expect(request.method, 'GET');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/playlists/bc1cc07a-3f31-418b-8019-ea0094138a6c/',
        );
        expect(playlist.title, 'Late Night Coding Radio');
        expect(playlist.tracks, hasLength(3));
        expect(playlist.version, 1);
      },
    );

    test('an id with a slash is written safely', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(samplePlaylist()), 200),
      );

      await _repositoryWith(adapter).fetchPlaylist('a/b');

      expect(adapter.requests.single.uri.path, '/api/playlists/a%2Fb/');
    });

    test(
      'a playlist that is not there (404) is an ApiException, notFound',
      () async {
        final repository = _repositoryWith(
          FakeHttpAdapter.answers(
            404,
            '{"detail": "No Playlist matches the given query."}',
          ),
        );

        await expectLater(
          repository.fetchPlaylist('x'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.notFound,
            ),
          ),
        );
      },
    );

    test('an answer that is not a playlist is a problem', () async {
      final repository = _repositoryWith(FakeHttpAdapter.answers(200, '[]'));

      await expectLater(
        repository.fetchPlaylist('x'),
        throwsA(isA<ApiException>()),
      );
    });

    test('a server that is off is noNetwork', () async {
      final repository = _repositoryWith(FakeHttpAdapter.down());

      await expectLater(
        repository.fetchPlaylist('x'),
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

  group('fetchMembers', () {
    test(
      'asks GET playlists/{id}/members/ and keeps the order of the answer',
      () async {
        final adapter = FakeHttpAdapter(
          (options) async => jsonAnswer(
            jsonEncode([
              samplePlaylistMember(),
              samplePlaylistMember(
                id: 'm2',
                userName: 'Alice Wonder',
                role: 'EDITOR',
              ),
            ]),
            200,
          ),
        );

        final members = await _repositoryWith(adapter).fetchMembers('p1');

        final request = adapter.requests.single;
        expect(request.method, 'GET');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/playlists/p1/members/',
        );
        expect(members.map((m) => m.name), ['Bob Dylan', 'Alice Wonder']);
        expect(members.map((m) => m.role), [
          PlaylistRole.owner,
          PlaylistRole.editor,
        ]);
      },
    );

    test('a row that is not a member is left out', () async {
      final adapter = FakeHttpAdapter(
        (options) async => jsonAnswer(
          jsonEncode([
            {'title': 'x'},
            samplePlaylistMember(),
            'text',
            samplePlaylistMember(id: 'm9', role: 'ADMIN'),
          ]),
          200,
        ),
      );

      expect(await _repositoryWith(adapter).fetchMembers('p1'), hasLength(1));
    });

    test(
      'an answer that is not a list is a problem; a 404 is notFound',
      () async {
        await expectLater(
          _repositoryWith(FakeHttpAdapter.answers(200, '{}'))
              .fetchMembers('p1'),
          throwsA(isA<ApiException>()),
        );
        await expectLater(
          _repositoryWith(
            FakeHttpAdapter.answers(404, '{"detail": "Not found."}'),
          ).fetchMembers('p1'),
          throwsA(
            isA<ApiException>().having(
              (e) => e.kind,
              'kind',
              ApiErrorKind.notFound,
            ),
          ),
        );
      },
    );
  });

  group('addTrack', () {
    const full = Track(
      id: '3135556',
      title: 'Get Lucky',
      artist: 'Daft Punk',
      album: 'Random Access Memories',
      artworkUrl: 'https://cdn.example.com/cover.jpg',
      durationSec: 369,
      previewUrl: 'https://cdn.example.com/preview.mp3',
    );

    FakeHttpAdapter answering(int status, Object body) {
      return FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(body), status),
      );
    }

    test(
      'asks POST playlists/{id}/tracks/ with the song, and gives the row',
      () async {
        final adapter = answering(
          201,
          samplePlaylistTrack(
            id: 'row-9',
            trackId: '3135556',
            title: 'Get Lucky',
            artist: 'Daft Punk',
            position: 4000.0,
            addedByName: 'Alice Wonder',
          ),
        );

        final row = await _repositoryWith(adapter).addTrack('p-1', full);

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/playlists/p-1/tracks/',
        );
        expect(request.data, {
          'track_id': '3135556',
          'title': 'Get Lucky',
          'artist': 'Daft Punk',
          'album_art_url': 'https://cdn.example.com/cover.jpg',
          'preview_audio_url': 'https://cdn.example.com/preview.mp3',
          'duration_sec': 369,
        });
        expect(row.id, 'row-9');
        expect(row.title, 'Get Lucky');
        expect(row.position, 4000.0);
        expect(row.addedByName, 'Alice Wonder');
      },
    );

    test('a song with no cover and no preview sends neither (the backend refuses null)', () async {
      final adapter = answering(201, samplePlaylistTrack());

      await _repositoryWith(
        adapter,
      ).addTrack('p-1', const Track(id: '7', title: 'Bare', artist: 'Nobody'));

      expect(adapter.requests.single.data, {
        'track_id': '7',
        'title': 'Bare',
        'artist': 'Nobody',
        'duration_sec': 0,
      });
    });

    test('the id of the playlist is put in the address safely', () async {
      final adapter = answering(201, samplePlaylistTrack());

      await _repositoryWith(adapter).addTrack('a b/c', full);

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b%2Fc/tracks/',
      );
    });

    test('a 403 is an ApiException with the sentence of the backend', () async {
      final adapter = answering(403, {
        'error':
            'You do not have editor permissions for this licensed playlist.',
      });

      await expectLater(
        _repositoryWith(adapter).addTrack('p-1', full),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'You do not have editor permissions for this licensed playlist.',
              ),
        ),
      );
    });

    test('an answer that is not a song is an ApiException', () async {
      await expectLater(
        _repositoryWith(answering(201, {'oops': true})).addTrack('p-1', full),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('removeTrack', () {
    test('asks DELETE playlists/{id}/tracks/{rowId}/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Track removed from playlist."}',
      );

      await _repositoryWith(adapter).removeTrack('p-1', 'row-9');

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/playlists/p-1/tracks/row-9/',
      );
    });

    test('the ids are put in the address safely', () async {
      final adapter = FakeHttpAdapter.answers(200, '{}');

      await _repositoryWith(adapter).removeTrack('a b', 'c/d');

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b/tracks/c%2Fd/',
      );
    });

    test('a row that is not there is a 404 (kind notFound)', () async {
      final adapter = FakeHttpAdapter.answers(
        404,
        '{"detail": "No PlaylistTrack matches the given query."}',
      );

      await expectLater(
        _repositoryWith(adapter).removeTrack('p-1', 'gone'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('a 403 is an ApiException with the sentence of the backend', () async {
      final adapter = FakeHttpAdapter.answers(
        403,
        '{"error": "You do not have editor permissions for this licensed playlist."}',
      );

      await expectLater(
        _repositoryWith(adapter).removeTrack('p-1', 'row'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'You do not have editor permissions for this licensed playlist.',
          ),
        ),
      );
    });
  });

  group('reorderTrack', () {
    FakeHttpAdapter answering(int status, Object body) {
      return FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(body), status),
      );
    }

    final saved = {
      'message': 'Track reordered successfully.',
      'new_version': 4,
      'new_position': 3500.0,
    };

    test(
      'asks PUT playlists/{id}/reorder/ with the move, and gives the result',
      () async {
        final adapter = answering(200, saved);

        final result = await _repositoryWith(adapter).reorderTrack(
          'p-1',
          rowId: 'row-9',
          previousPosition: 3000.0,
          nextPosition: 4000.0,
          expectedVersion: 3,
        );

        final request = adapter.requests.single;
        expect(request.method, 'PUT');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/playlists/p-1/reorder/',
        );
        expect(request.data, {
          'track_id': 'row-9',
          'prev_position': 3000.0,
          'next_position': 4000.0,
          'expected_version': 3,
        });
        expect(result.version, 4);
        expect(result.position, 3500.0);
      },
    );

    test('at the ends the numbers are sent as null', () async {
      final adapter = answering(200, saved);

      await _repositoryWith(adapter).reorderTrack(
        'p-1',
        rowId: 'row-9',
        previousPosition: null,
        nextPosition: 1000.0,
        expectedVersion: 1,
      );
      await _repositoryWith(adapter).reorderTrack(
        'p-1',
        rowId: 'row-9',
        previousPosition: 1000.0,
        nextPosition: null,
        expectedVersion: 1,
      );

      expect(adapter.requests[0].data, containsPair('prev_position', null));
      expect(adapter.requests[0].data, containsPair('next_position', 1000.0));
      expect(adapter.requests[1].data, containsPair('prev_position', 1000.0));
      expect(adapter.requests[1].data, containsPair('next_position', null));
    });

    test('the number can come as a whole number', () async {
      final adapter = answering(200, {'new_version': 2, 'new_position': 500});

      final result = await _repositoryWith(adapter).reorderTrack(
        'p-1',
        rowId: 'r',
        previousPosition: null,
        nextPosition: 1000.0,
        expectedVersion: 1,
      );

      expect(result.position, 500.0);
      expect(result.position, isA<double>());
    });

    test('the id of the playlist is put in the address safely', () async {
      final adapter = answering(200, saved);

      await _repositoryWith(adapter).reorderTrack(
        'a b/c',
        rowId: 'r',
        previousPosition: null,
        nextPosition: null,
        expectedVersion: 1,
      );

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b%2Fc/reorder/',
      );
    });

    test('a 409 is an ApiException of kind conflict', () async {
      final adapter = answering(409, {
        'error': 'Concurrent modification detected!',
        'conflict': true,
        'current_server_version': 5,
      });

      await expectLater(
        _repositoryWith(adapter).reorderTrack(
          'p-1',
          rowId: 'r',
          previousPosition: null,
          nextPosition: null,
          expectedVersion: 3,
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.conflict,
          ),
        ),
      );
    });

    test('a 403 is an ApiException with the sentence of the backend', () async {
      final adapter = answering(403, {
        'error':
            'You do not have editor permissions for this licensed playlist.',
      });

      await expectLater(
        _repositoryWith(adapter).reorderTrack(
          'p-1',
          rowId: 'r',
          previousPosition: null,
          nextPosition: null,
          expectedVersion: 3,
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'You do not have editor permissions for this licensed playlist.',
              ),
        ),
      );
    });

    test('an answer with no version or no number is an ApiException', () async {
      for (final body in [
        <String, Object?>{},
        {'new_version': 2},
        {'new_position': 5.0},
        {'new_version': 'x', 'new_position': 5.0},
        {'new_version': 2, 'new_position': null},
      ]) {
        await expectLater(
          _repositoryWith(answering(200, body)).reorderTrack(
            'p-1',
            rowId: 'r',
            previousPosition: null,
            nextPosition: null,
            expectedVersion: 1,
          ),
          throwsA(isA<ApiException>()),
          reason: '$body',
        );
      }
    });

    test('a server that is off is noNetwork', () async {
      final adapter = FakeHttpAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'off',
        ),
      );

      await expectLater(
        _repositoryWith(adapter).reorderTrack(
          'p-1',
          rowId: 'r',
          previousPosition: null,
          nextPosition: null,
          expectedVersion: 1,
        ),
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

  group('updatePlaylist', () {
    FakeHttpAdapter answering(int status, Object body) {
      return FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(body), status),
      );
    }

    test('asks PATCH playlists/{id}/ with only what changed, and gives the playlist', () async {
      final adapter = answering(
        200,
        samplePlaylist(id: 'p-1', title: 'New title', isPublic: false),
      );

      final fresh = await _repositoryWith(adapter).updatePlaylist(
        'p-1',
        const PlaylistChanges(title: ' New title ', isPublic: false),
      );

      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/playlists/p-1/',
      );
      expect(request.data, {'title': 'New title', 'is_public': false});
      expect(fresh.id, 'p-1');
      expect(fresh.title, 'New title');
      expect(fresh.isPublic, isFalse);
    });

    test('the id of the playlist is put in the address safely', () async {
      final adapter = answering(200, samplePlaylist(id: 'a b'));

      await _repositoryWith(adapter)
          .updatePlaylist('a b/c', const PlaylistChanges(title: 'x'));

      expect(adapter.requests.single.uri.path, '/api/playlists/a%20b%2Fc/');
    });

    test('a refused title (400) is an ApiException with the sentence of the backend', () async {
      final adapter = answering(400, {
        'title': ['This field may not be blank.'],
      });

      await expectLater(
        _repositoryWith(adapter)
            .updatePlaylist('p-1', const PlaylistChanges(title: ' ')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.invalid)
              .having(
                (e) => e.fieldErrors['title'],
                'title',
                'This field may not be blank.',
              ),
        ),
      );
    });

    test('a 403 and a 404 are ApiExceptions of their kind', () async {
      await expectLater(
        _repositoryWith(answering(403, {'detail': 'No.'}))
            .updatePlaylist('p-1', const PlaylistChanges(title: 'x')),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.forbidden,
          ),
        ),
      );
      await expectLater(
        _repositoryWith(answering(404, {'detail': 'Not found.'}))
            .updatePlaylist('p-1', const PlaylistChanges(title: 'x')),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('an answer that is not a playlist is an ApiException', () async {
      await expectLater(
        _repositoryWith(answering(200, {'oops': true}))
            .updatePlaylist('p-1', const PlaylistChanges(title: 'x')),
        throwsA(isA<ApiException>()),
      );
    });

    test('a server that is off is noNetwork', () async {
      final adapter = FakeHttpAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'off',
        ),
      );

      await expectLater(
        _repositoryWith(adapter)
            .updatePlaylist('p-1', const PlaylistChanges(title: 'x')),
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

  group('inviteMember', () {
    FakeHttpAdapter answering(int status, Object body) {
      return FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(body), status),
      );
    }

    test(
      'asks POST playlists/{id}/members/ with the person and the role',
      () async {
        final adapter = answering(200, {
          'message': 'Sara Chen added to playlist with role VIEWER.',
        });

        await _repositoryWith(adapter)
            .inviteMember('p-1', 'u-7', PlaylistRole.viewer);

        final request = adapter.requests.single;
        expect(request.method, 'POST');
        expect(
          request.uri.toString(),
          'http://localhost:8000/api/playlists/p-1/members/',
        );
        expect(request.data, {'user_id': 'u-7', 'role': 'VIEWER'});
      },
    );

    test('an editor is sent as EDITOR', () async {
      final adapter = answering(200, {'message': 'ok'});

      await _repositoryWith(adapter)
          .inviteMember('p-1', 'u-7', PlaylistRole.editor);

      expect(adapter.requests.single.data, {
        'user_id': 'u-7',
        'role': 'EDITOR',
      });
    });

    test('the id of the playlist is put in the address safely', () async {
      final adapter = answering(200, {'message': 'ok'});

      await _repositoryWith(adapter)
          .inviteMember('a b/c', 'u-7', PlaylistRole.viewer);

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b%2Fc/members/',
      );
    });

    test('a 403 is an ApiException with the sentence of the backend', () async {
      final adapter = answering(403, {
        'error': 'Only the playlist creator can invite members.',
      });

      await expectLater(
        _repositoryWith(adapter)
            .inviteMember('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the playlist creator can invite members.',
              ),
        ),
      );
    });

    test('a 400 and a 404 are ApiExceptions of their kind', () async {
      await expectLater(
        _repositoryWith(
          answering(400, {'error': 'The owner is already in the playlist.'}),
        ).inviteMember('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The owner is already in the playlist.',
          ),
        ),
      );
      await expectLater(
        _repositoryWith(
          answering(404, {'detail': 'No User matches the given query.'}),
        ).inviteMember('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('a server that is off is noNetwork', () async {
      final adapter = FakeHttpAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'off',
        ),
      );

      await expectLater(
        _repositoryWith(adapter)
            .inviteMember('p-1', 'u-7', PlaylistRole.viewer),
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

  group('changeMemberRole', () {
    FakeHttpAdapter answering(int status, Object body) {
      return FakeHttpAdapter(
        (options) async => jsonAnswer(jsonEncode(body), status),
      );
    }

    test('asks PATCH playlists/{id}/members/{userId}/ with the role, and gives the person', () async {
      final adapter = answering(
        200,
        samplePlaylistMember(
          user: 'u-7',
          userName: 'Sara Chen',
          role: 'VIEWER',
        ),
      );

      final member = await _repositoryWith(adapter)
          .changeMemberRole('p-1', 'u-7', PlaylistRole.viewer);

      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/playlists/p-1/members/u-7/',
      );
      expect(request.data, {'role': 'VIEWER'});
      expect(member.userId, 'u-7');
      expect(member.role, PlaylistRole.viewer);
    });

    test('an editor is sent as EDITOR', () async {
      final adapter = answering(200, samplePlaylistMember(role: 'EDITOR'));

      await _repositoryWith(adapter)
          .changeMemberRole('p-1', 'u-7', PlaylistRole.editor);

      expect(adapter.requests.single.data, {'role': 'EDITOR'});
    });

    test('the ids are put in the address safely', () async {
      final adapter = answering(200, samplePlaylistMember());

      await _repositoryWith(adapter)
          .changeMemberRole('a b', 'c/d', PlaylistRole.viewer);

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b/members/c%2Fd/',
      );
    });

    test('a 403 is an ApiException with the sentence of the backend', () async {
      final adapter = answering(403, {
        'error': 'Only the playlist creator can change roles.',
      });

      await expectLater(
        _repositoryWith(adapter)
            .changeMemberRole('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the playlist creator can change roles.',
              ),
        ),
      );
    });

    test('a 400 and a 404 are ApiExceptions of their kind', () async {
      await expectLater(
        _repositoryWith(
          answering(400, {'error': 'The role of the owner cannot be changed.'}),
        ).changeMemberRole('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The role of the owner cannot be changed.',
          ),
        ),
      );
      await expectLater(
        _repositoryWith(
          answering(404, {
            'detail': 'No PlaylistMember matches the given query.',
          }),
        ).changeMemberRole('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('an answer that is not a person is an ApiException', () async {
      await expectLater(
        _repositoryWith(answering(200, {'oops': true}))
            .changeMemberRole('p-1', 'u-7', PlaylistRole.viewer),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('removeMember', () {
    test('asks DELETE playlists/{id}/members/{userId}/', () async {
      final adapter = FakeHttpAdapter.answers(
        200,
        '{"message": "Sara Chen removed from the playlist."}',
      );

      await _repositoryWith(adapter).removeMember('p-1', 'u-7');

      final request = adapter.requests.single;
      expect(request.method, 'DELETE');
      expect(
        request.uri.toString(),
        'http://localhost:8000/api/playlists/p-1/members/u-7/',
      );
    });

    test('the ids are put in the address safely', () async {
      final adapter = FakeHttpAdapter.answers(200, '{}');

      await _repositoryWith(adapter).removeMember('a b', 'c/d');

      expect(
        adapter.requests.single.uri.path,
        '/api/playlists/a%20b/members/c%2Fd/',
      );
    });

    test('a 403, a 400 and a 404 are ApiExceptions of their kind', () async {
      await expectLater(
        _repositoryWith(
          FakeHttpAdapter.answers(
            403,
            '{"error": "Only the playlist creator can remove other members."}',
          ),
        ).removeMember('p-1', 'u-7'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.kind, 'kind', ApiErrorKind.forbidden)
              .having(
                (e) => e.message,
                'message',
                'Only the playlist creator can remove other members.',
              ),
        ),
      );
      await expectLater(
        _repositoryWith(
          FakeHttpAdapter.answers(
            400,
            '{"error": "The owner cannot be removed from the playlist."}',
          ),
        ).removeMember('p-1', 'u-7'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'The owner cannot be removed from the playlist.',
          ),
        ),
      );
      await expectLater(
        _repositoryWith(
          FakeHttpAdapter.answers(404, '{"detail": "Not found."}'),
        ).removeMember('p-1', 'u-7'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.kind,
            'kind',
            ApiErrorKind.notFound,
          ),
        ),
      );
    });

    test('a server that is off is noNetwork', () async {
      final adapter = FakeHttpAdapter(
        (options) async => throw DioException.connectionError(
          requestOptions: options,
          reason: 'off',
        ),
      );

      await expectLater(
        _repositoryWith(adapter).removeMember('p-1', 'u-7'),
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

import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
import 'package:app/data/new_playlist.dart';
import 'package:app/data/playlist.dart';
import 'package:app/data/playlists_repository.dart';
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
}

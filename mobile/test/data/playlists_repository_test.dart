import 'dart:convert';

import 'package:app/core/api/api_client.dart';
import 'package:app/core/api/api_exception.dart';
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
}
